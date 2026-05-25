import mongoose, { Schema, Document } from 'mongoose';

export type AssetType = 'stock' | 'etf' | 'crypto' | 'commodity';

export interface IAsset extends Document {
  symbol: string;
  name: string;
  type: AssetType;
  current_price: number;
  change_percent: number;   // % thay đổi giá trong ngày
  market_cap?: number;      // Vốn hóa thị trường (USD)
  volume?: number;          // Khối lượng giao dịch
  high_52w?: number;        // Giá cao nhất 52 tuần
  low_52w?: number;         // Giá thấp nhất 52 tuần
  description?: string;     // Mô tả ngắn về tài sản
  isActive: boolean;        // Trạng thái niêm yết
}
 
const AssetSchema: Schema = new Schema(
  {
    symbol: {
      type: String,
      required: [true, 'Symbol is required'],
      unique: true,
      uppercase: true,
      trim: true,
      index: true,
    },
    name: {
      type: String,
      required: [true, 'Name is required'],
      trim: true,
    },
    type: {
      type: String,
      enum: ['stock', 'etf', 'crypto', 'commodity'],
      default: 'stock',
    },
    current_price: {
      type: Number,
      required: [true, 'Current price is required'],
      min: [0, 'Price must be non-negative'],
    },
    change_percent: {
      type: Number,
      default: 0,
    },
    market_cap: { type: Number, default: null },
    volume: { type: Number, default: null },
    high_52w: { type: Number, default: null },
    low_52w: { type: Number, default: null },
    description: { type: String, trim: true, default: '' },
    isActive: { type: Boolean, default: true },
  },
  {
    timestamps: true,           // Tự động thêm createdAt, updatedAt
    versionKey: false,
  }
);

export default mongoose.model<IAsset>('Asset', AssetSchema);
