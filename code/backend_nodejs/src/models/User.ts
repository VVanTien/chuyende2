import mongoose, { Schema, Document } from 'mongoose';

export interface IUser extends Document {
  email: string;
  password?: string;
  name: string;
  phone?: string;
  location?: string;
  avatar?: string;
  balance: number;        // Tiền mặt khả dụng
  invested: number;       // Tổng tiền đang đầu tư
  profit: number;         // Lãi/lỗ thực hiện tích lũy
  isActive: boolean;
}

const UserSchema: Schema = new Schema(
  {
    email: {
      type: String,
      required: [true, 'Email is required'],
      unique: true,
      lowercase: true,
      trim: true,
    },
    password: {
      type: String,
      required: [true, 'Password is required'],
      minlength: 6,
    },
    name: {
      type: String,
      required: [true, 'Name is required'],
      trim: true,
    },
    phone:    { type: String, trim: true, default: '' },
    location: { type: String, trim: true, default: '' },
    avatar:   { type: String, default: '' },
    balance:  { type: Number, default: 0 },
    invested: { type: Number, default: 0 },
    profit:   { type: Number, default: 0 },
    isActive: { type: Boolean, default: true },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

export default mongoose.model<IUser>('User', UserSchema);
