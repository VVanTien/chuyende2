import mongoose, { Schema, Document } from 'mongoose';

export interface IPriceHistory extends Document {
  asset_symbol: string;
  price: number;
  timestamp: Date;
  type: '1H' | '1D' | '1W' | '1M';
}

const PriceHistorySchema: Schema = new Schema({
  asset_symbol: { type: String, required: true },
  price: { type: Number, required: true },
  timestamp: { type: Date, required: true, default: Date.now },
  type: { type: String, enum: ['1H', '1D', '1W', '1M'], required: true }
}, {
  timestamps: false
});

export default mongoose.model<IPriceHistory>('PriceHistory', PriceHistorySchema);
