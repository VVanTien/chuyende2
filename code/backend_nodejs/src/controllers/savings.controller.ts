import { Response } from 'express';
import mongoose from 'mongoose';
import SavingsPlan from '../models/SavingsPlan';
import User from '../models/User';
import { AuthRequest } from '../middleware/auth.middleware';

// ─── Helpers ──────────────────────────────────────────────────────────────────

/** Tính lãi dựa vào loại: simple / compound */
function calcInterest(
  principal: number,
  annualRate: number,
  termMonths: number,
  type: 'simple' | 'compound'
): { interest: number; payout: number } {
  const r = annualRate / 100;
  const t = termMonths / 12;

  let payout: number;
  if (type === 'compound') {
    // Ghép lãi theo tháng: A = P * (1 + r/12)^(12*t)
    payout = principal * Math.pow(1 + r / 12, termMonths);
  } else {
    // Lãi đơn: A = P * (1 + r * t)
    payout = principal * (1 + r * t);
  }

  const interest = payout - principal;
  return { interest: +interest.toFixed(2), payout: +payout.toFixed(2) };
}

/** Lãi suất mặc định theo kỳ hạn (có thể tuỳ chỉnh) */
const DEFAULT_RATES: Record<number, number> = {
  1:  3.5,
  3:  4.5,
  6:  5.5,
  12: 6.5,
  24: 7.0,
  36: 7.5,
};

// ─────────────────────────────────────────────────────────────
// GET /api/savings → Danh sách kế hoạch tiết kiệm của user
// ─────────────────────────────────────────────────────────────
export const getSavingsPlans = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const plans = await SavingsPlan.find({ user_id: req.user.id })
      .sort({ createdAt: -1 });

    // Cập nhật status nếu đã đến hạn
    const now = new Date();
    const updates = plans.map(async (p) => {
      if (p.status === 'ACTIVE' && p.maturity_date <= now) {
        p.status = 'MATURED';
        await p.save();
      }
      return p;
    });
    const updated = await Promise.all(updates);

    // Tổng hợp overview
    const active   = updated.filter(p => p.status === 'ACTIVE');
    const matured  = updated.filter(p => p.status === 'MATURED');

    const totalPrincipal = active.reduce((s, p) => s + p.principal, 0);
    const totalInterest  = active.reduce((s, p) => s + p.total_interest, 0);
    const totalPayout    = active.reduce((s, p) => s + p.total_payout, 0);

    res.json({
      success: true,
      data: {
        overview: {
          active_count:      active.length,
          matured_count:     matured.length,
          total_principal:   +totalPrincipal.toFixed(2),
          total_interest:    +totalInterest.toFixed(2),
          total_payout:      +totalPayout.toFixed(2),
        },
        plans: updated,
        default_rates: DEFAULT_RATES,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// GET /api/savings/:id → Chi tiết 1 kế hoạch
// ─────────────────────────────────────────────────────────────
export const getSavingsPlanById = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const plan = await SavingsPlan.findOne({
      _id: req.params.id,
      user_id: req.user.id,
    });
    if (!plan) {
      res.status(404).json({ success: false, message: 'Savings plan not found' });
      return;
    }
    res.json({ success: true, data: plan });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/savings → Tạo kế hoạch tiết kiệm mới
// Body: { name, principal, term_months, interest_type?, interest_rate? }
// ─────────────────────────────────────────────────────────────
export const createSavingsPlan = async (req: AuthRequest, res: Response): Promise<void> => {
  const session = await mongoose.startSession();
  session.startTransaction();
  try {
    const {
      name,
      principal,
      term_months,
      interest_type = 'simple',
      interest_rate,          // optional, dùng default nếu không truyền
    } = req.body;

    // Validate
    if (!name || !principal || !term_months) {
      res.status(400).json({ success: false, message: 'name, principal, term_months are required' });
      return;
    }
    if (principal < 1) {
      res.status(400).json({ success: false, message: 'Principal must be at least $1' });
      return;
    }
    if (![1, 3, 6, 12, 24, 36].includes(Number(term_months))) {
      res.status(400).json({ success: false, message: 'term_months must be one of: 1, 3, 6, 12, 24, 36' });
      return;
    }

    const rate: number = interest_rate ?? DEFAULT_RATES[Number(term_months)];
    const { interest, payout } = calcInterest(
      Number(principal), rate, Number(term_months), interest_type
    );

    // Kiểm tra số dư
    const user = await User.findById(req.user.id).session(session);
    if (!user) {
      await session.abortTransaction();
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }
    if (user.balance < Number(principal)) {
      await session.abortTransaction();
      res.status(400).json({
        success: false,
        message: `Insufficient balance. Available: $${user.balance.toFixed(2)}`,
      });
      return;
    }

    // Tính ngày đáo hạn
    const startDate = new Date();
    const maturityDate = new Date(startDate);
    maturityDate.setMonth(maturityDate.getMonth() + Number(term_months));

    // Trừ tiền khỏi ví
    user.balance -= Number(principal);
    await user.save({ session });

    // Tạo kế hoạch
    const [plan] = await SavingsPlan.create(
      [{
        user_id:       req.user.id,
        name,
        principal:     Number(principal),
        interest_rate: rate,
        term_months:   Number(term_months),
        interest_type,
        start_date:    startDate,
        maturity_date: maturityDate,
        total_interest: interest,
        total_payout:   payout,
        status: 'ACTIVE',
      }],
      { session }
    );

    await session.commitTransaction();

    res.status(201).json({
      success: true,
      message: `Savings plan "${name}" created successfully!`,
      data: plan,
    });
  } catch (error: any) {
    await session.abortTransaction();
    res.status(500).json({ success: false, message: error.message });
  } finally {
    session.endSession();
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/savings/:id/withdraw → Tất toán (rút tiền) kế hoạch
// Tất toán sớm: chỉ nhận lãi đơn × tỷ lệ thời gian đã qua
// ─────────────────────────────────────────────────────────────
export const withdrawSavingsPlan = async (req: AuthRequest, res: Response): Promise<void> => {
  const session = await mongoose.startSession();
  session.startTransaction();
  try {
    const plan = await SavingsPlan.findOne({
      _id: req.params.id,
      user_id: req.user.id,
    }).session(session);

    if (!plan) {
      await session.abortTransaction();
      res.status(404).json({ success: false, message: 'Savings plan not found' });
      return;
    }
    if (plan.status === 'WITHDRAWN') {
      await session.abortTransaction();
      res.status(400).json({ success: false, message: 'Plan already withdrawn' });
      return;
    }

    const now = new Date();
    const isMatured = now >= plan.maturity_date;

    let payout: number;
    if (isMatured) {
      payout = plan.total_payout;       // Nhận đủ gốc + lãi
    } else {
      // Tất toán sớm: lãi suất giảm còn 50% + tính theo ngày đã gửi
      const totalDays     = (plan.maturity_date.getTime() - plan.start_date.getTime()) / 86_400_000;
      const elapsedDays   = (now.getTime() - plan.start_date.getTime()) / 86_400_000;
      const ratio         = Math.min(elapsedDays / totalDays, 1);
      const earlyInterest = plan.total_interest * ratio * 0.5;   // 50% lãi
      payout = +(plan.principal + earlyInterest).toFixed(2);
    }

    // Cộng tiền vào ví
    const user = await User.findById(req.user.id).session(session);
    if (!user) {
      await session.abortTransaction();
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }
    user.balance += payout;
    await user.save({ session });

    // Cập nhật plan
    plan.status       = 'WITHDRAWN';
    plan.withdrawn_at = now;
    plan.early_payout = payout;
    await plan.save({ session });

    await session.commitTransaction();

    res.json({
      success: true,
      message: isMatured
        ? `Matured withdrawal: $${payout.toFixed(2)} added to wallet`
        : `Early withdrawal: $${payout.toFixed(2)} added (penalty applied)`,
      data: {
        payout,
        is_early: !isMatured,
        new_balance: +user.balance.toFixed(2),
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
// GET /api/savings/rates → Lấy bảng lãi suất mặc định
// ─────────────────────────────────────────────────────────────
export const getDefaultRates = async (req: AuthRequest, res: Response): Promise<void> => {
  res.json({ success: true, data: DEFAULT_RATES });
};
