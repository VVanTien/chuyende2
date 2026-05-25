import { Response } from 'express';
import bcrypt from 'bcrypt';
import path from 'path';
import fs from 'fs';
import User from '../models/User';
import Portfolio from '../models/Portfolio';
import Watchlist from '../models/Watchlist';
import Asset from '../models/Asset';
import PriceHistory from '../models/PriceHistory';
import { AuthRequest } from '../middleware/auth.middleware';

// ─────────────────────────────────────────────────────────────
// GET /api/user/dashboard → Tổng quan tài khoản + chart mock
// ─────────────────────────────────────────────────────────────
export const getDashboard = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const user = await User.findById(req.user.id).select('-password');
    if (!user) {
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }

    const portfolios = await Portfolio.find({ user_id: req.user.id });

    // Tính tổng giá trị hiện tại của danh mục
    let currentValue = 0;
    const holdings = await Promise.all(
      portfolios.map(async (p) => {
        const asset = await Asset.findOne({ symbol: p.symbol }).select('current_price change_percent name');
        const marketValue = (asset?.current_price ?? p.avg_price) * p.quantity;
        currentValue += marketValue;
        const pnl = marketValue - p.total_invested;
        const pnlPct = p.total_invested > 0 ? (pnl / p.total_invested) * 100 : 0;
        return {
          symbol:       p.symbol,
          name:         asset?.name ?? p.symbol,
          quantity:     p.quantity,
          avg_price:    p.avg_price,
          current_price: asset?.current_price ?? p.avg_price,
          market_value: +marketValue.toFixed(2),
          pnl:          +pnl.toFixed(2),
          pnl_pct:      +pnlPct.toFixed(2),
        };
      })
    );

    const totalAssets    = user.balance + currentValue;
    const unrealizedPnL  = currentValue - user.invested;
    const unrealizedPct  = user.invested > 0 ? (unrealizedPnL / user.invested) * 100 : 0;

    res.json({
      success: true,
      data: {
        name:            user.name,
        avatar:          user.avatar,
        balance:         user.balance,
        invested:        user.invested,
        current_value:   +currentValue.toFixed(2),
        total_assets:    +totalAssets.toFixed(2),
        realized_pnl:    user.profit,
        unrealized_pnl:  +unrealizedPnL.toFixed(2),
        unrealized_pct:  +unrealizedPct.toFixed(2),
        holdings,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// GET /api/user/portfolio/:symbol/performance
// ?type=1H|1D|1W|1M   default: 1H
// ?limit=60            default: 60
// → Trả về biến động giá trị holding của user theo thời gian
// ─────────────────────────────────────────────────────────────
export const getHoldingPerformance = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const symbol = (req.params.symbol as string).toUpperCase();
    const type   = (['1H', '1D', '1W', '1M'].includes(req.query.type as string)
      ? req.query.type as string : '1H');
    const limit  = Math.min(Number(req.query.limit) || 60, 500);

    // 1. Lấy holding của user cho symbol này
    const holding = await Portfolio.findOne({ user_id: req.user.id, symbol });
    if (!holding) {
      res.status(404).json({ success: false, message: `You don't hold ${symbol}` });
      return;
    }

    // 2. Lấy thông tin asset hiện tại
    const asset = await Asset.findOne({ symbol }).select('name current_price change_percent');

    const qty        = holding.quantity;
    const avgCost    = holding.avg_price;
    const invested   = holding.total_invested;  // = avgCost * qty ban đầu
    const currentPrice = asset?.current_price ?? avgCost;
    const marketValue  = +(currentPrice * qty).toFixed(2);
    const pnl          = +(marketValue - invested).toFixed(2);
    const pnlPct       = invested > 0 ? +((pnl / invested) * 100).toFixed(2) : 0;

    // 3. Lấy lịch sử giá và nhân với số lượng holding → value theo thời gian
    const priceHistory = await PriceHistory
      .find({ asset_symbol: symbol, type })
      .sort({ timestamp: 1 })
      .limit(limit)
      .select('price timestamp -_id');

    const performance = priceHistory.map((p) => ({
      timestamp: p.timestamp,
      price:     +p.price.toFixed(2),
      value:     +(p.price * qty).toFixed(2),  // giá trị holding tại thời điểm đó
      invested:  +invested.toFixed(2),         // đường tham chiếu (cost basis)
    }));

    res.json({
      success: true,
      data: {
        symbol,
        name:          asset?.name ?? symbol,
        quantity:      qty,
        avg_cost:      +avgCost.toFixed(2),
        invested:      +invested.toFixed(2),
        current_price: +currentPrice.toFixed(2),
        market_value:  marketValue,
        pnl,
        pnl_pct:       pnlPct,
        performance,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// GET /api/user/portfolio/history
// ?type=1H|1D|1W|1M   default: 1H
// ?limit=60            default: 60
// → Trả về biểu đồ Tổng giá trị tài sản (Total Portfolio Value) theo thời gian
// ─────────────────────────────────────────────────────────────
export const getPortfolioHistory = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const user = await User.findById(req.user.id);
    if (!user) {
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }

    const type   = (['1H', '1D', '1W', '1M'].includes(req.query.type as string) ? req.query.type as string : '1H');
    const limit  = Math.min(Number(req.query.limit) || 60, 500);

    const portfolios = await Portfolio.find({ user_id: req.user.id });
    
    // Nếu chưa đầu tư mã nào, biểu đồ đi ngang = balance
    if (portfolios.length === 0) {
      const flatHistory = [];
      const now = new Date();
      for (let i = limit; i >= 0; i--) {
        const t = new Date(now.getTime() - i * 60 * 1000); // Tạm lùi 1 phút mỗi điểm
        flatHistory.push({
          timestamp: t.toISOString(),
          price: user.balance
        });
      }
      res.json({ success: true, data: flatHistory });
      return;
    }

    // Lấy history của BTC (hoặc 1 mã chuẩn) để làm trục thời gian chung
    const baseHistory = await PriceHistory
      .find({ asset_symbol: 'BTC', type })
      .sort({ timestamp: 1 })
      .limit(limit)
      .select('timestamp -_id');

    const timestamps = baseHistory.map(b => b.timestamp);
    if (timestamps.length === 0) {
      res.json({ success: true, data: [] });
      return;
    }

    // Lấy lịch sử giá của TẤT CẢ các mã user đang giữ
    const allHistories = await Promise.all(
      portfolios.map(async (p) => {
        const history = await PriceHistory
          .find({ asset_symbol: p.symbol, type, timestamp: { $in: timestamps } })
          .sort({ timestamp: 1 })
          .select('price timestamp -_id');
        
        // Tạo map { timestamp: price }
        const priceMap: Record<string, number> = {};
        history.forEach(h => {
          priceMap[(h.timestamp as Date).toISOString()] = h.price;
        });
        
        return { quantity: p.quantity, priceMap, avg_price: p.avg_price };
      })
    );

    // Tính tổng giá trị tại từng thời điểm
    const aggregatedHistory = timestamps.map(t => {
      const tIso = (t as Date).toISOString();
      let totalValue = user.balance; // Bắt đầu bằng tiền mặt
      
      for (const h of allHistories) {
        // Nếu không có giá tại thời điểm đó, dùng tạm avg_price
        const priceAtT = h.priceMap[tIso] ?? h.avg_price;
        totalValue += priceAtT * h.quantity;
      }

      return {
        timestamp: t,
        price: +totalValue.toFixed(2)
      };
    });

    res.json({ success: true, data: aggregatedHistory });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// GET /api/user/profile → Thông tin cá nhân
// ─────────────────────────────────────────────────────────────
export const getProfile = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const user = await User.findById(req.user.id).select('-password');
    if (!user) {
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }

    res.json({
      success: true,
      data: {
        id:       user._id,
        name:     user.name,
        email:    user.email,
        phone:    user.phone,
        location: user.location,
        avatar:   user.avatar,
        balance:  user.balance,
        invested: user.invested,
        profit:   user.profit,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// PUT /api/user/profile → Cập nhật thông tin cá nhân
// Body: { name?, phone?, location?, avatar? }
// ─────────────────────────────────────────────────────────────
export const updateProfile = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    // Không cho phép tự sửa email/password qua đây
    const { name, phone, location, avatar } = req.body;

    const user = await User.findByIdAndUpdate(
      req.user.id,
      { $set: { name, phone, location, avatar } },
      { new: true, runValidators: true }
    ).select('-password');

    if (!user) {
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }

    res.json({ success: true, data: user });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// PUT /api/user/change-password → Đổi mật khẩu
// Body: { current_password, new_password }
// ─────────────────────────────────────────────────────────────
export const changePassword = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const { current_password, new_password } = req.body;

    if (!current_password || !new_password) {
      res.status(400).json({ success: false, message: 'current_password and new_password are required' });
      return;
    }
    if (new_password.length < 6) {
      res.status(400).json({ success: false, message: 'New password must be at least 6 characters' });
      return;
    }

    const user = await User.findById(req.user.id);
    if (!user) {
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }

    const isMatch = await bcrypt.compare(current_password, user.password as string);
    if (!isMatch) {
      res.status(400).json({ success: false, message: 'Current password is incorrect' });
      return;
    }

    const salt = await bcrypt.genSalt(10);
    user.password = await bcrypt.hash(new_password, salt);
    await user.save();

    res.json({ success: true, message: 'Password changed successfully' });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// GET /api/user/portfolio → Danh mục đầu tư chi tiết
// ─────────────────────────────────────────────────────────────
export const getPortfolio = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const portfolios = await Portfolio.find({ user_id: req.user.id });

    let totalInvested  = 0;
    let totalCurrent   = 0;

    const holdings = await Promise.all(
      portfolios.map(async (p) => {
        const asset = await Asset.findOne({ symbol: p.symbol })
          .select('name current_price change_percent type');

        const currentPrice = asset?.current_price ?? p.avg_price;
        const marketValue  = currentPrice * p.quantity;
        const pnl          = marketValue - p.total_invested;
        const pnlPct       = p.total_invested > 0 ? (pnl / p.total_invested) * 100 : 0;

        totalInvested += p.total_invested;
        totalCurrent  += marketValue;

        return {
          symbol:         p.symbol,
          name:           asset?.name ?? p.symbol,
          type:           asset?.type ?? 'stock',
          quantity:       p.quantity,
          avg_price:      +p.avg_price.toFixed(4),
          current_price:  +currentPrice.toFixed(4),
          total_invested: +p.total_invested.toFixed(2),
          market_value:   +marketValue.toFixed(2),
          pnl:            +pnl.toFixed(2),
          pnl_pct:        +pnlPct.toFixed(2),
          day_change_pct: asset?.change_percent ?? 0,
        };
      })
    );

    const totalPnL    = totalCurrent - totalInvested;
    const totalPnLPct = totalInvested > 0 ? (totalPnL / totalInvested) * 100 : 0;

    res.json({
      success: true,
      data: {
        summary: {
          total_invested:  +totalInvested.toFixed(2),
          current_value:   +totalCurrent.toFixed(2),
          total_pnl:       +totalPnL.toFixed(2),
          total_pnl_pct:   +totalPnLPct.toFixed(2),
        },
        holdings,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// GET /api/user/watchlist → Danh sách theo dõi
// ─────────────────────────────────────────────────────────────
export const getWatchlist = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const watchlists = await Watchlist.find({ user_id: req.user.id });

    const result = await Promise.all(
      watchlists.map(async (wl) => {
        const asset = await Asset.findOne({ symbol: wl.asset_symbol })
          .select('name current_price change_percent type');
        return {
          symbol:         wl.asset_symbol,
          name:           asset?.name ?? wl.asset_symbol,
          type:           asset?.type ?? 'stock',
          current_price:  asset?.current_price ?? 0,
          change_percent: asset?.change_percent ?? 0,
          added_at:       (wl as any).createdAt,
        };
      })
    );

    res.json({ success: true, data: result });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/user/watchlist → Thêm vào watchlist
// Body: { symbol }
// ─────────────────────────────────────────────────────────────
export const addToWatchlist = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const { symbol } = req.body;
    if (!symbol) {
      res.status(400).json({ success: false, message: 'symbol is required' });
      return;
    }

    const sym = String(symbol).toUpperCase();
    const asset = await Asset.findOne({ symbol: sym });
    if (!asset) {
      res.status(404).json({ success: false, message: `Asset '${sym}' not found` });
      return;
    }

    const existing = await Watchlist.findOne({ user_id: req.user.id, asset_symbol: sym });
    if (existing) {
      res.status(409).json({ success: false, message: `'${sym}' is already in your watchlist` });
      return;
    }

    const entry = await Watchlist.create({ user_id: req.user.id, asset_symbol: sym });
    res.status(201).json({ success: true, data: entry });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// DELETE /api/user/watchlist/:symbol → Xoá khỏi watchlist
// ─────────────────────────────────────────────────────────────
export const removeFromWatchlist = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const sym = (req.params.symbol as string).toUpperCase();
    const deleted = await Watchlist.findOneAndDelete({ user_id: req.user.id, asset_symbol: sym });

    if (!deleted) {
      res.status(404).json({ success: false, message: `'${sym}' not found in watchlist` });
      return;
    }

    res.json({ success: true, message: `'${sym}' removed from watchlist` });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/user/avatar → Upload ảnh đại diện
// multipart/form-data: field 'avatar'
// ─────────────────────────────────────────────────────────────
export const uploadAvatarController = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    if (!req.file) {
      res.status(400).json({ success: false, message: 'No file uploaded' });
      return;
    }

    // Xây dựng URL public để FE truy cập ảnh
    const avatarUrl = `/uploads/avatars/${req.file.filename}`;

    // Xoá ảnh cũ nếu có
    const user = await User.findById(req.user.id);
    if (user?.avatar && user.avatar.startsWith('/uploads/')) {
      const oldPath = path.join(process.cwd(), user.avatar);
      if (fs.existsSync(oldPath)) fs.unlinkSync(oldPath);
    }

    const updated = await User.findByIdAndUpdate(
      req.user.id,
      { $set: { avatar: avatarUrl } },
      { new: true }
    ).select('-password');

    res.json({ success: true, data: { avatar: avatarUrl, user: updated } });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};
