import { Request, Response } from 'express';
import Asset from '../models/Asset';
import PriceHistory from '../models/PriceHistory';

// ─────────────────────────────────────────────────────────────
// READ – Price History (GET /api/market/assets/:symbol/history)
// ?type=1H|1D|1W|1M   default: '1H'
// ?limit=48            default: 48
// ─────────────────────────────────────────────────────────────
export const getPriceHistory = async (req: Request, res: Response): Promise<void> => {
  try {
    const symbol = (req.params.symbol as string).toUpperCase();
    const type   = (['1H', '1D', '1W', '1M'].includes(req.query.type as string)
      ? req.query.type as string
      : '1H');
    const limit  = Math.min(Number(req.query.limit) || 48, 500);

    const history = await PriceHistory
      .find({ asset_symbol: symbol, type })
      .sort({ timestamp: 1 })         // Tăng dần → biểu đồ trái → phải
      .limit(limit)
      .select('price timestamp -_id');

    res.json({ success: true, data: history });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// READ – Trending (GET /api/market/trending)
// ?limit=10   (max 50)
// ?type=stock|etf|crypto|commodity  (optional, filter by type)
// ─────────────────────────────────────────────────────────────
export const getTrending = async (req: Request, res: Response): Promise<void> => {
  try {
    const limit = Math.min(Number(req.query.limit) || 10, 50);
    const type  = req.query.type as string | undefined;

    const filter: Record<string, any> = { isActive: true };
    if (type && ['stock', 'etf', 'crypto', 'commodity'].includes(type)) {
      filter.type = type;
    }

    const assets = await Asset.find(filter)
      .sort({ volume: -1 })
      .limit(limit)
      .select('symbol name type current_price change_percent market_cap volume');

    res.json({ success: true, data: assets });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// READ – All assets (GET /api/market/assets)
// Hỗ trợ: ?type=stock|etf|crypto|commodity, ?search=AAPL, ?page=1&limit=20
// ─────────────────────────────────────────────────────────────
export const getAllAssets = async (req: Request, res: Response): Promise<void> => {
  try {
    const { type, search, page = '1', limit = '20' } = req.query;

    const filter: Record<string, any> = { isActive: true };

    if (type) filter.type = type;
    if (search) {
      const regex = new RegExp(String(search), 'i');
      filter.$or = [{ symbol: regex }, { name: regex }];
    }

    const pageNum  = Math.max(Number(page), 1);
    const limitNum = Math.min(Number(limit), 100);
    const skip     = (pageNum - 1) * limitNum;

    const [assets, total] = await Promise.all([
      Asset.find(filter)
        .sort({ symbol: 1 })
        .skip(skip)
        .limit(limitNum)
        .select('symbol name type current_price change_percent market_cap'),
      Asset.countDocuments(filter),
    ]);

    res.json({
      success: true,
      data: assets,
      pagination: {
        total,
        page: pageNum,
        limit: limitNum,
        totalPages: Math.ceil(total / limitNum),
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// READ – Asset detail (GET /api/market/assets/:symbol)
// ─────────────────────────────────────────────────────────────
export const getAssetDetail = async (req: Request, res: Response): Promise<void> => {
  try {
    const symbol = (req.params.symbol as string).toUpperCase();
    const asset  = await Asset.findOne({ symbol, isActive: true });

    if (!asset) {
      res.status(404).json({ success: false, message: `Asset '${symbol}' not found` });
      return;
    }

    const history = await PriceHistory.find({ asset_symbol: symbol })
      .sort({ timestamp: -1 })
      .limit(100)
      .select('price timestamp -_id');

    res.json({
      success: true,
      data: {
        symbol:         asset.symbol,
        name:           asset.name,
        type:           asset.type,
        current_price:  asset.current_price,
        change_percent: asset.change_percent,
        market_cap:     asset.market_cap,
        volume:         asset.volume,
        high_52w:       asset.high_52w,
        low_52w:        asset.low_52w,
        description:    asset.description,
        history,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// CREATE – Thêm mã cổ phiếu (POST /api/market/assets)
// ─────────────────────────────────────────────────────────────
export const createAsset = async (req: Request, res: Response): Promise<void> => {
  try {
    const {
      symbol, name, type, current_price,
      change_percent, market_cap, volume,
      high_52w, low_52w, description,
    } = req.body;

    // Kiểm tra trùng symbol
    const existing = await Asset.findOne({ symbol: symbol?.toUpperCase() });
    if (existing) {
      res.status(409).json({
        success: false,
        message: `Asset with symbol '${symbol.toUpperCase()}' already exists`,
      });
      return;
    }

    const asset = await Asset.create({
      symbol, name, type, current_price,
      change_percent, market_cap, volume,
      high_52w, low_52w, description,
    });

    res.status(201).json({ success: true, data: asset });
  } catch (error: any) {
    // Validation error từ Mongoose
    if (error.name === 'ValidationError') {
      res.status(400).json({ success: false, message: error.message });
      return;
    }
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// UPDATE – Cập nhật mã cổ phiếu (PUT /api/market/assets/:symbol)
// ─────────────────────────────────────────────────────────────
export const updateAsset = async (req: Request, res: Response): Promise<void> => {
  try {
    const symbol = (req.params.symbol as string).toUpperCase();

    // Không cho phép đổi symbol qua đây
    delete req.body.symbol;

    const asset = await Asset.findOneAndUpdate(
      { symbol },
      { $set: req.body },
      { new: true, runValidators: true }
    );

    if (!asset) {
      res.status(404).json({ success: false, message: `Asset '${symbol}' not found` });
      return;
    }

    res.json({ success: true, data: asset });
  } catch (error: any) {
    if (error.name === 'ValidationError') {
      res.status(400).json({ success: false, message: error.message });
      return;
    }
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// UPDATE PRICE – Cập nhật giá realtime (PATCH /api/market/assets/:symbol/price)
// Endpoint riêng để cập nhật giá nhanh, không cần gửi toàn bộ object
// ─────────────────────────────────────────────────────────────
export const updateAssetPrice = async (req: Request, res: Response): Promise<void> => {
  try {
    const symbol         = (req.params.symbol as string).toUpperCase();
    const { current_price, change_percent } = req.body;

    if (current_price === undefined) {
      res.status(400).json({ success: false, message: 'current_price is required' });
      return;
    }

    const asset = await Asset.findOneAndUpdate(
      { symbol },
      { $set: { current_price, ...(change_percent !== undefined && { change_percent }) } },
      { new: true, runValidators: true }
    ).select('symbol current_price change_percent updatedAt');

    if (!asset) {
      res.status(404).json({ success: false, message: `Asset '${symbol}' not found` });
      return;
    }

    res.json({ success: true, data: asset });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// DELETE – Xoá mềm (PATCH isActive=false) (DELETE /api/market/assets/:symbol)
// ─────────────────────────────────────────────────────────────
export const deleteAsset = async (req: Request, res: Response): Promise<void> => {
  try {
    const symbol = (req.params.symbol as string).toUpperCase();

    const asset = await Asset.findOneAndUpdate(
      { symbol },
      { $set: { isActive: false } },
      { new: true }
    );

    if (!asset) {
      res.status(404).json({ success: false, message: `Asset '${symbol}' not found` });
      return;
    }

    res.json({ success: true, message: `Asset '${symbol}' has been deactivated` });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};
