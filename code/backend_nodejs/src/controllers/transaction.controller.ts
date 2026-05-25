import { Response } from 'express';
import mongoose from 'mongoose';
import Transaction from '../models/Transaction';
import Portfolio from '../models/Portfolio';
import Asset from '../models/Asset';
import User from '../models/User';
import { AuthRequest } from '../middleware/auth.middleware';

// ─────────────────────────────────────────────────────────────
// GET /api/transactions  → Lịch sử giao dịch (có filter/page)
// Query: ?type=BUY|SELL|DEPOSIT|WITHDRAW, ?page=1, ?limit=20
// ─────────────────────────────────────────────────────────────
export const getTransactions = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const { type, page = '1', limit = '20' } = req.query;

    const filter: Record<string, any> = { user_id: req.user.id };
    if (type) filter.type = String(type).toUpperCase();

    const pageNum  = Math.max(Number(page), 1);
    const limitNum = Math.min(Number(limit), 100);
    const skip     = (pageNum - 1) * limitNum;

    const [transactions, total] = await Promise.all([
      Transaction.find(filter)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limitNum),
      Transaction.countDocuments(filter),
    ]);

    res.json({
      success: true,
      data: transactions,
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
// GET /api/transactions/stats  → Thống kê lịch sử giao dịch theo ngày
// Query: ?days=30 (mặc định 30, tối đa 365)
// Response: { summary, daily: [{ date, buy_count, buy_total, sell_count, sell_total }] }
// ─────────────────────────────────────────────────────────────
export const getTransactionStats = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const days = Math.min(Math.max(Number(req.query.days) || 30, 7), 365);
    const from = new Date();
    from.setDate(from.getDate() - days + 1);
    from.setHours(0, 0, 0, 0);

    const userId = new mongoose.Types.ObjectId(req.user.id);

    // Aggregate: nhóm theo ngày + loại giao dịch
    const agg = await Transaction.aggregate([
      {
        $match: {
          user_id:   userId,
          type:      { $in: ['BUY', 'SELL'] },
          status:    'COMPLETED',
          createdAt: { $gte: from },
        },
      },
      {
        $group: {
          _id: {
            date: { $dateToString: { format: '%Y-%m-%d', date: '$createdAt' } },
            type: '$type',
          },
          count:        { $sum: 1 },
          total_amount: { $sum: '$total_amount' },
          total_qty:    { $sum: '$quantity' },
        },
      },
      { $sort: { '_id.date': 1 } },
    ]);

    // Build map: date → { buy, sell } với zero-fill toàn bộ khoảng ngày
    const map: Record<string, {
      buy_count: number; buy_total: number; buy_qty: number;
      sell_count: number; sell_total: number; sell_qty: number;
    }> = {};

    for (let i = 0; i < days; i++) {
      const d = new Date(from);
      d.setDate(d.getDate() + i);
      const key = d.toISOString().slice(0, 10);
      map[key] = { buy_count: 0, buy_total: 0, buy_qty: 0, sell_count: 0, sell_total: 0, sell_qty: 0 };
    }

    for (const row of agg) {
      const date = row._id.date as string;
      if (!map[date]) continue;
      if (row._id.type === 'BUY') {
        map[date].buy_count  = row.count;
        map[date].buy_total  = +row.total_amount.toFixed(2);
        map[date].buy_qty    = +row.total_qty.toFixed(4);
      } else {
        map[date].sell_count = row.count;
        map[date].sell_total = +row.total_amount.toFixed(2);
        map[date].sell_qty   = +row.total_qty.toFixed(4);
      }
    }

    const daily = Object.entries(map).map(([date, v]) => ({ date, ...v }));

    const totalBuy  = daily.reduce((s, r) => s + r.buy_total,  0);
    const totalSell = daily.reduce((s, r) => s + r.sell_total, 0);

    res.json({
      success: true,
      data: {
        days,
        summary: {
          total_buy:          +totalBuy.toFixed(2),
          total_sell:         +totalSell.toFixed(2),
          net_pnl:            +(totalSell - totalBuy).toFixed(2),
          total_transactions: daily.reduce((s, r) => s + r.buy_count + r.sell_count, 0),
        },
        daily,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
export const getTransactionById = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const transaction = await Transaction.findOne({
      _id: req.params.id,
      user_id: req.user.id,
    });

    if (!transaction) {
      res.status(404).json({ success: false, message: 'Transaction not found' });
      return;
    }

    res.json({ success: true, data: transaction });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/transactions/buy  → Mua cổ phiếu
// Body: { symbol, quantity, price? }
//   price tùy chọn – nếu không truyền sẽ lấy current_price từ DB
// ─────────────────────────────────────────────────────────────
export const buyAsset = async (req: AuthRequest, res: Response): Promise<void> => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const { symbol, quantity, note } = req.body;

    if (!symbol || !quantity || quantity <= 0) {
      res.status(400).json({ success: false, message: 'symbol and quantity (>0) are required' });
      await session.abortTransaction();
      return;
    }

    // Lấy asset
    const asset = await Asset.findOne({ symbol: (symbol as string).toUpperCase(), isActive: true }).session(session);
    if (!asset) {
      res.status(404).json({ success: false, message: `Asset '${symbol}' not found` });
      await session.abortTransaction();
      return;
    }

    const execPrice    = asset.current_price;
    const total_amount = execPrice * quantity;
    const fee          = +(total_amount * 0.001).toFixed(2); // Phí 0.1%
    const totalCost    = total_amount + fee;

    // Kiểm tra số dư
    const user = await User.findById(req.user.id).session(session);
    if (!user || user.balance < totalCost) {
      res.status(400).json({ success: false, message: 'Insufficient balance' });
      await session.abortTransaction();
      return;
    }

    // Tạo transaction record
    const [transaction] = await Transaction.create(
      [{
        user_id:      req.user.id,
        type:         'BUY',
        asset_symbol: asset.symbol,
        quantity,
        price:        execPrice,
        total_amount,
        fee,
        note,
        status:       'COMPLETED',
      }],
      { session }
    );

    // Cập nhật portfolio (weighted average price)
    const portfolio = await Portfolio.findOne({ user_id: req.user.id, symbol: asset.symbol }).session(session);
    if (portfolio) {
      const newTotalInvested = portfolio.total_invested + total_amount;
      const newQuantity      = portfolio.quantity + quantity;
      portfolio.avg_price      = newTotalInvested / newQuantity;
      portfolio.quantity       = newQuantity;
      portfolio.total_invested = newTotalInvested;
      await portfolio.save({ session });
    } else {
      await Portfolio.create(
        [{ user_id: req.user.id, symbol: asset.symbol, quantity, avg_price: execPrice, total_invested: total_amount }],
        { session }
      );
    }

    // Trừ balance, cộng invested
    user.balance  -= totalCost;
    user.invested += total_amount;
    await user.save({ session });

    await session.commitTransaction();

    res.status(201).json({
      success: true,
      message: `Successfully bought ${quantity} ${asset.symbol}`,
      data: {
        transaction_id: transaction._id,
        symbol:         asset.symbol,
        quantity,
        price:          execPrice,
        total_amount,
        fee,
        new_balance:    user.balance,
      },
    });
  } catch (error: any) {
    await session.abortTransaction();
    res.status(500).json({ success: false, message: error.message });
  } finally {
    session.endSession();
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/transactions/sell  → Bán cổ phiếu
// Body: { symbol, quantity, price? }
// ─────────────────────────────────────────────────────────────
export const sellAsset = async (req: AuthRequest, res: Response): Promise<void> => {
  const session = await mongoose.startSession();
  session.startTransaction();

  try {
    const { symbol, quantity, note } = req.body;

    if (!symbol || !quantity || quantity <= 0) {
      res.status(400).json({ success: false, message: 'symbol and quantity (>0) are required' });
      await session.abortTransaction();
      return;
    }

    // Kiểm tra portfolio
    const portfolio = await Portfolio.findOne({
      user_id: req.user.id,
      symbol:  String(symbol).toUpperCase(),
    }).session(session);

    if (!portfolio || portfolio.quantity < quantity) {
      res.status(400).json({ success: false, message: `Not enough shares to sell. You own ${portfolio?.quantity ?? 0} shares.` });
      await session.abortTransaction();
      return;
    }

    const asset = await Asset.findOne({ symbol: String(symbol).toUpperCase() }).session(session);
    if (!asset) {
      res.status(404).json({ success: false, message: `Asset '${symbol}' not found` });
      await session.abortTransaction();
      return;
    }

    const execPrice    = asset.current_price;
    const total_amount = execPrice * quantity;
    const fee          = +(total_amount * 0.001).toFixed(2); // Phí 0.1%
    const netReceived  = total_amount - fee;

    // Tính lãi/lỗ cho lần bán này
    const costBasis    = portfolio.avg_price * quantity;
    const realizedPnL  = +(netReceived - costBasis).toFixed(2);

    // Tạo transaction record
    const [transaction] = await Transaction.create(
      [{
        user_id:      req.user.id,
        type:         'SELL',
        asset_symbol: asset.symbol,
        quantity,
        price:        execPrice,
        total_amount,
        fee,
        note,
        status:       'COMPLETED',
      }],
      { session }
    );

    // Cập nhật portfolio
    const sellInvested   = portfolio.avg_price * quantity;
    portfolio.quantity       -= quantity;
    portfolio.total_invested -= sellInvested;

    if (portfolio.quantity === 0) {
      await Portfolio.deleteOne({ _id: portfolio._id }).session(session);
    } else {
      await portfolio.save({ session });
    }

    // Cập nhật balance, invested, profit của user
    const user = await User.findById(req.user.id).session(session);
    if (user) {
      user.balance  += netReceived;
      user.invested -= sellInvested;
      user.profit   += realizedPnL;
      await user.save({ session });
    }

    await session.commitTransaction();

    res.status(201).json({
      success: true,
      message: `Successfully sold ${quantity} ${asset.symbol}`,
      data: {
        transaction_id: transaction._id,
        symbol:         asset.symbol,
        quantity,
        price:          execPrice,
        total_amount,
        fee,
        realized_pnl:   realizedPnL,
        new_balance:    user?.balance,
      },
    });
  } catch (error: any) {
    await session.abortTransaction();
    res.status(500).json({ success: false, message: error.message });
  } finally {
    session.endSession();
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/transactions/deposit  → Nạp tiền vào tài khoản
// Body: { amount, note? }
// ─────────────────────────────────────────────────────────────
export const deposit = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const { amount, note } = req.body;

    if (!amount || amount <= 0) {
      res.status(400).json({ success: false, message: 'amount must be greater than 0' });
      return;
    }

    const [transaction] = await Promise.all([
      Transaction.create({
        user_id:      req.user.id,
        type:         'DEPOSIT',
        quantity:     0,
        price:        amount,
        total_amount: amount,
        fee:          0,
        note,
        status:       'COMPLETED',
      }),
      User.findByIdAndUpdate(req.user.id, { $inc: { balance: amount } }),
    ]);

    const user = await User.findById(req.user.id).select('balance');

    res.status(201).json({
      success: true,
      message: `Deposited $${amount.toFixed(2)} successfully`,
      data: {
        transaction_id: (transaction as any)._id,
        amount,
        new_balance:    user?.balance,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/transactions/withdraw  → Rút tiền khỏi tài khoản
// Body: { amount, note? }
// ─────────────────────────────────────────────────────────────
export const withdraw = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const { amount, note } = req.body;

    if (!amount || amount <= 0) {
      res.status(400).json({ success: false, message: 'amount must be greater than 0' });
      return;
    }

    const user = await User.findById(req.user.id);
    if (!user || user.balance < amount) {
      res.status(400).json({ success: false, message: 'Insufficient balance' });
      return;
    }

    const [transaction] = await Promise.all([
      Transaction.create({
        user_id:      req.user.id,
        type:         'WITHDRAW',
        quantity:     0,
        price:        amount,
        total_amount: amount,
        fee:          0,
        note,
        status:       'COMPLETED',
      }),
      User.findByIdAndUpdate(req.user.id, { $inc: { balance: -amount } }),
    ]);

    res.status(201).json({
      success: true,
      message: `Withdrawn $${amount.toFixed(2)} successfully`,
      data: {
        transaction_id: (transaction as any)._id,
        amount,
        new_balance:    user.balance - amount,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};
