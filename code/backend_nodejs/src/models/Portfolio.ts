import mongoose, { Schema, Document } from 'mongoose';

export interface IPortfolio extends Document {
  user_id: mongoose.Types.ObjectId;
  symbol: string;
  quantity: number;
  avg_price: number;      // Giá mua trung bình (weighted average)
  total_invested: number; // Tổng tiền đã đầu tư vào mã này
}

const PortfolioSchema: Schema = new Schema(
  {
    user_id: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    symbol: {
      type: String,
      required: true,
      uppercase: true,
      trim: true,
    },
    quantity: {
      type: Number,
      required: true,
      default: 0,
      min: [0, 'Quantity must be non-negative'],
    },
    avg_price: {
      type: Number,
      required: true,
      default: 0,
    },
    total_invested: {
      type: Number,
      default: 0,
    },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

// Index kép: mỗi user chỉ có 1 record cho mỗi mã
PortfolioSchema.index({ user_id: 1, symbol: 1 }, { unique: true });

export default mongoose.model<IPortfolio>('Portfolio', PortfolioSchema);
