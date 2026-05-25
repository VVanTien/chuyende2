import mongoose, { Schema, Document } from 'mongoose';

export interface ITransaction extends Document {
  user_id: mongoose.Types.ObjectId;
  type: 'BUY' | 'SELL' | 'DEPOSIT' | 'WITHDRAW';
  asset_symbol?: string;   // Null nếu là DEPOSIT/WITHDRAW
  quantity: number;
  price: number;           // Giá tại thời điểm giao dịch
  total_amount: number;    // quantity * price (hoặc số tiền deposit/withdraw)
  fee: number;             // Phí giao dịch
  note?: string;
  status: 'PENDING' | 'COMPLETED' | 'FAILED';
}

const TransactionSchema: Schema = new Schema(
  {
    user_id: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    type: {
      type: String,
      enum: ['BUY', 'SELL', 'DEPOSIT', 'WITHDRAW'],
      required: true,
    },
    asset_symbol: {
      type: String,
      uppercase: true,
      default: null,
    },
    quantity: {
      type: Number,
      default: 0,
      min: [0, 'Quantity must be non-negative'],
    },
    price: {
      type: Number,
      required: true,
      min: [0, 'Price must be non-negative'],
    },
    total_amount: {
      type: Number,
      required: true,
    },
    fee: {
      type: Number,
      default: 0,
    },
    note: { type: String, trim: true, default: '' },
    status: {
      type: String,
      enum: ['PENDING', 'COMPLETED', 'FAILED'],
      default: 'COMPLETED',
    },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

export default mongoose.model<ITransaction>('Transaction', TransactionSchema);
