import mongoose, { Schema, Document } from 'mongoose';

export interface IWatchlist extends Document {
  user_id: mongoose.Types.ObjectId;
  asset_symbol: string;
}

const WatchlistSchema: Schema = new Schema({
  user_id: { type: Schema.Types.ObjectId, ref: 'User', required: true },
  asset_symbol: { type: String, required: true }
}, {
  timestamps: true
});

export default mongoose.model<IWatchlist>('Watchlist', WatchlistSchema);
