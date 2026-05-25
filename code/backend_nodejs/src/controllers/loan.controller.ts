import { Response } from 'express';
import mongoose from 'mongoose';
import Loan from '../models/Loan';
import User from '../models/User';
import { AuthRequest } from '../middleware/auth.middleware';

// ─── Helpers ──────────────────────────────────────────────────────────────────

/** Tính số tiền trả hàng tháng (EMI) theo công thức annuity:
 *  M = P * [r(1+r)^n] / [(1+r)^n - 1]
 *  r = monthly rate = annualRate / 12 / 100
 */
function calcEMI(principal: number, annualRate: number, termMonths: number) {
  const r = annualRate / 12 / 100;
  let monthly: number;

  if (r === 0) {
    monthly = principal / termMonths;
  } else {
    const factor = Math.pow(1 + r, termMonths);
    monthly = principal * (r * factor) / (factor - 1);
  }

  const totalRepayment = monthly * termMonths;
  const totalInterest  = totalRepayment - principal;

  return {
    monthly:  +monthly.toFixed(2),
    totalRepayment: +totalRepayment.toFixed(2),
    totalInterest:  +totalInterest.toFixed(2),
  };
}

/** Lãi suất mặc định theo mục đích vay */
const PURPOSE_RATES: Record<string, number> = {
  home:      5.5,
  car:       7.0,
  education: 4.5,
  business:  9.0,
  personal:  11.0,
  other:     12.0,
};

// ─────────────────────────────────────────────────────────────
// GET /api/loans → Danh sách khoản vay của user
// ─────────────────────────────────────────────────────────────
export const getLoans = async (req: AuthRequest, res: Response): Promise<void> => {
  try {
    const loans = await Loan.find({ user_id: req.user.id }).sort({ createdAt: -1 });

    // Tự động cập nhật trạng thái OVERDUE
    const now = new Date();
    const updates = loans.map(async (loan) => {
      if (loan.status === 'ACTIVE' && loan.next_payment_date < now) {
        loan.status = 'OVERDUE';
        await loan.save();
      }
      return loan;
    });
    const updated = await Promise.all(updates);

    const active   = updated.filter(l => l.status === 'ACTIVE');
    const overdue  = updated.filter(l => l.status === 'OVERDUE');
    const paidOff  = updated.filter(l => l.status === 'PAID_OFF');

    const totalDebt    = [...active, ...overdue].reduce((s, l) => s + l.remaining, 0);
    const totalMonthly = [...active, ...overdue].reduce((s, l) => s + l.monthly_payment, 0);

    res.json({
      success: true,
      data: {
        overview: {
          active_count:   active.length,
          overdue_count:  overdue.length,
          paid_count:     paidOff.length,
          total_debt:     +totalDebt.toFixed(2),
          monthly_burden: +totalMonthly.toFixed(2),
        },
        loans:         updated,
        purpose_rates: PURPOSE_RATES,
      },
    });
  } catch (error: any) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ─────────────────────────────────────────────────────────────
// GET /api/loans/rates → Bảng lãi suất mặc định
// ─────────────────────────────────────────────────────────────
export const getLoanRates = async (req: AuthRequest, res: Response): Promise<void> => {
  res.json({ success: true, data: PURPOSE_RATES });
};

// ─────────────────────────────────────────────────────────────
// POST /api/loans → Tạo khoản vay mới (disbursement → cộng ví)
// Body: { purpose, principal, term_months, interest_rate?, purpose_note? }
// ─────────────────────────────────────────────────────────────
export const createLoan = async (req: AuthRequest, res: Response): Promise<void> => {
  const session = await mongoose.startSession();
  session.startTransaction();
  try {
    const { purpose, principal, term_months, interest_rate, purpose_note } = req.body;

    // Validate
    if (!purpose || !principal || !term_months) {
      res.status(400).json({
        success: false,
        message: 'purpose, principal, term_months are required',
      });
      return;
    }
    if (!['home', 'car', 'education', 'business', 'personal', 'other'].includes(purpose)) {
      res.status(400).json({ success: false, message: 'Invalid loan purpose' });
      return;
    }
    if (![3, 6, 12, 24, 36, 60].includes(Number(term_months))) {
      res.status(400).json({
        success: false,
        message: 'term_months must be one of: 3, 6, 12, 24, 36, 60',
      });
      return;
    }
    if (Number(principal) < 100) {
      res.status(400).json({ success: false, message: 'Minimum loan amount is $100' });
      return;
    }

    const rate = interest_rate ?? PURPOSE_RATES[purpose];
    const { monthly, totalRepayment, totalInterest } = calcEMI(
      Number(principal), rate, Number(term_months)
    );

    const user = await User.findById(req.user.id).session(session);
    if (!user) {
      await session.abortTransaction();
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }

    const startDate    = new Date();
    const dueDate      = new Date(startDate);
    dueDate.setMonth(dueDate.getMonth() + Number(term_months));

    const nextPayment  = new Date(startDate);
    nextPayment.setMonth(nextPayment.getMonth() + 1);

    // Giải ngân: cộng tiền vào ví
    user.balance += Number(principal);
    await user.save({ session });

    const [loan] = await Loan.create(
      [{
        user_id:           req.user.id,
        purpose,
        purpose_note:      purpose_note ?? '',
        principal:         Number(principal),
        interest_rate:     rate,
        term_months:       Number(term_months),
        monthly_payment:   monthly,
        total_interest:    totalInterest,
        total_repayment:   totalRepayment,
        amount_paid:       0,
        remaining:         totalRepayment,
        start_date:        startDate,
        due_date:          dueDate,
        next_payment_date: nextPayment,
        payments_made:     0,
        status:            'ACTIVE',
      }],
      { session }
    );

    await session.commitTransaction();

    res.status(201).json({
      success: true,
      message: `Loan of $${Number(principal).toFixed(2)} disbursed to your wallet!`,
      data: loan,
    });
  } catch (error: any) {
    await session.abortTransaction();
    res.status(500).json({ success: false, message: error.message });
  } finally {
    session.endSession();
  }
};

// ─────────────────────────────────────────────────────────────
// POST /api/loans/:id/repay → Trả một kỳ (mặc định) hoặc trả trước (custom amount)
// Body: { amount?: number }
// ─────────────────────────────────────────────────────────────
export const repayLoan = async (req: AuthRequest, res: Response): Promise<void> => {
  const session = await mongoose.startSession();
  session.startTransaction();
  try {
    const loan = await Loan.findOne({
      _id: req.params.id,
      user_id: req.user.id,
    }).session(session);

    if (!loan) {
      await session.abortTransaction();
      res.status(404).json({ success: false, message: 'Loan not found' });
      return;
    }
    if (loan.status === 'PAID_OFF' || loan.status === 'REJECTED') {
      await session.abortTransaction();
      res.status(400).json({
        success: false,
        message: `Cannot repay a ${loan.status} loan`,
      });
      return;
    }

    const user = await User.findById(req.user.id).session(session);
    if (!user) {
      await session.abortTransaction();
      res.status(404).json({ success: false, message: 'User not found' });
      return;
    }

    let payAmount = req.body.amount ? Number(req.body.amount) : loan.monthly_payment;
    if (isNaN(payAmount) || payAmount <= 0) {
      await session.abortTransaction();
      res.status(400).json({ success: false, message: 'Invalid payment amount' });
      return;
    }

    // Không cho trả lố số nợ còn lại
    if (payAmount > loan.remaining) {
      payAmount = loan.remaining;
    }

    let penalty = 0;
    // Phạt trả trước 2% trên phần tiền trả dư (so với EMI hàng tháng), 
    // chỉ áp dụng nếu khoản vay còn lớn hơn EMI
    if (payAmount > loan.monthly_payment && loan.remaining > loan.monthly_payment) {
      const extraPayment = payAmount - loan.monthly_payment;
      penalty = extraPayment * 0.02; // Phạt 2%
    }

    const totalDeduction = payAmount + penalty;

    if (user.balance < totalDeduction) {
      await session.abortTransaction();
      res.status(400).json({
        success: false,
        message: `Insufficient balance. Need \$${totalDeduction.toFixed(2)}` + 
                 (penalty > 0 ? ` (includes \$${penalty.toFixed(2)} early repayment fee)` : ''),
      });
      return;
    }

    user.balance   -= totalDeduction;
    loan.amount_paid += payAmount;
    loan.remaining   = +(loan.remaining - payAmount).toFixed(2);
    loan.payments_made += 1;

    const nextPay = new Date(loan.next_payment_date);
    nextPay.setMonth(nextPay.getMonth() + 1);
    loan.next_payment_date = nextPay;

    if (loan.remaining <= 0) {
      loan.remaining = 0;
      loan.status    = 'PAID_OFF';
    } else {
      loan.status = 'ACTIVE';
    }

    await user.save({ session });
    await loan.save({ session });
    await session.commitTransaction();

    let msg = loan.status === 'PAID_OFF'
        ? '🎉 Loan fully paid off!'
        : `Payment of \$${payAmount.toFixed(2)} successful.`;
    
    if (penalty > 0) {
      msg += ` (Early repayment fee: \$${penalty.toFixed(2)})`;
    }

    res.json({
      success: true,
      message: msg,
      data: {
        amount_paid:   payAmount,
        penalty_fee:   penalty,
        total_deducted: totalDeduction,
        remaining:     loan.remaining,
        status:        loan.status,
        new_balance:   +user.balance.toFixed(2),
        payments_made: loan.payments_made,
      },
    });
  } catch (error: any) {
    await session.abortTransaction();
    res.status(500).json({ success: false, message: error.message });
  } finally {
    session.endSession();
  }
};
