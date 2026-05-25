import mongoose, { Schema, Document } from 'mongoose';

export type LoanStatus = 'PENDING' | 'ACTIVE' | 'PAID_OFF' | 'REJECTED' | 'OVERDUE';
export type LoanPurpose =
  | 'home'
  | 'car'
  | 'education'
  | 'business'
  | 'personal'
  | 'other';

export interface ILoan extends Document {
  user_id:           mongoose.Types.ObjectId;
  purpose:           LoanPurpose;
  purpose_note?:     string;           // Ghi chú mục đích
  principal:         number;           // Số tiền vay
  interest_rate:     number;           // Lãi suất %/năm
  term_months:       number;           // Kỳ hạn (tháng)
  monthly_payment:   number;           // Trả hàng tháng (ẩn)
  total_interest:    number;           // Tổng lãi phải trả
  total_repayment:   number;           // Tổng phải trả (gốc + lãi)
  amount_paid:       number;           // Số tiền đã trả
  remaining:         number;           // Số tiền còn lại
  start_date:        Date;
  due_date:          Date;             // Ngày đến hạn cuối
  next_payment_date: Date;             // Ngày trả kỳ tới
  payments_made:     number;           // Số kỳ đã thanh toán
  status:            LoanStatus;
}

const LoanSchema: Schema = new Schema(
  {
    user_id: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    purpose: {
      type: String,
      enum: ['home', 'car', 'education', 'business', 'personal', 'other'],
      required: true,
    },
    purpose_note: { type: String, trim: true, maxlength: 200 },
    principal:   { type: Number, required: true, min: 100 },
    interest_rate: { type: Number, required: true, min: 0 },
    term_months: {
      type: Number,
      required: true,
      enum: [3, 6, 12, 24, 36, 60],
    },
    monthly_payment: { type: Number, required: true },
    total_interest:  { type: Number, required: true },
    total_repayment: { type: Number, required: true },
    amount_paid:     { type: Number, default: 0 },
    remaining:       { type: Number, required: true },
    start_date:      { type: Date, required: true },
    due_date:        { type: Date, required: true },
    next_payment_date: { type: Date, required: true },
    payments_made:   { type: Number, default: 0 },
    status: {
      type: String,
      enum: ['PENDING', 'ACTIVE', 'PAID_OFF', 'REJECTED', 'OVERDUE'],
      default: 'ACTIVE',
    },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

export default mongoose.model<ILoan>('Loan', LoanSchema);
