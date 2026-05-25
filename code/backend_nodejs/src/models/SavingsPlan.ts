import mongoose, { Schema, Document } from 'mongoose';

export interface ISavingsPlan extends Document {
  user_id:        mongoose.Types.ObjectId;
  name:           string;
  principal:      number;          // Số tiền gốc
  interest_rate:  number;          // Lãi suất %/năm
  term_months:    number;          // Kỳ hạn (tháng)
  interest_type:  'simple' | 'compound';  // Đơn | kép
  start_date:     Date;
  maturity_date:  Date;            // Ngày đáo hạn
  status:         'ACTIVE' | 'MATURED' | 'WITHDRAWN';
  total_interest: number;          // Lãi dự kiến khi đáo hạn
  total_payout:   number;          // Gốc + lãi khi đáo hạn
  withdrawn_at?:  Date;            // Ngày tất toán sớm (nếu có)
  early_payout?:  number;          // Số tiền nhận khi tất toán sớm
}

const SavingsPlanSchema: Schema = new Schema(
  {
    user_id: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    name: {
      type: String,
      required: true,
      trim: true,
      maxlength: 100,
    },
    principal: {
      type: Number,
      required: true,
      min: [1, 'Principal must be at least $1'],
    },
    interest_rate: {
      type: Number,
      required: true,
      min: 0,
    },
    term_months: {
      type: Number,
      required: true,
      enum: [1, 3, 6, 12, 24, 36],
    },
    interest_type: {
      type: String,
      enum: ['simple', 'compound'],
      default: 'simple',
    },
    start_date: { type: Date, required: true },
    maturity_date: { type: Date, required: true },
    status: {
      type: String,
      enum: ['ACTIVE', 'MATURED', 'WITHDRAWN'],
      default: 'ACTIVE',
    },
    total_interest: { type: Number, required: true },
    total_payout:   { type: Number, required: true },
    withdrawn_at:   { type: Date,   default: null },
    early_payout:   { type: Number, default: null },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

export default mongoose.model<ISavingsPlan>('SavingsPlan', SavingsPlanSchema);
