import express from 'express';
import path from 'path';
import dotenv from 'dotenv';
import cors from 'cors';
import { createServer } from 'http';
import { Server as SocketServer } from 'socket.io';
import connectDB from './config/db';

import authRoutes from './routes/auth.routes';
import userRoutes from './routes/user.routes';
import marketRoutes from './routes/market.routes';
import transactionRoutes from './routes/transaction.routes';
import savingsRoutes     from './routes/savings.routes';
import loanRoutes        from './routes/loan.routes';

import { initSocket, startCleanupJob } from './socket/priceSocket';

dotenv.config();
connectDB();

const app = express();

app.use(cors({
    origin: '*',
    credentials: true,
}));

app.use(express.json());

// Serve ảnh đại diện dạng static
app.use('/uploads', express.static(path.join(process.cwd(), 'uploads')));

app.use('/api/auth', authRoutes);
app.use('/api/user', userRoutes);
app.use('/api/market', marketRoutes);
app.use('/api/transactions', transactionRoutes);
app.use('/api/savings',      savingsRoutes);
app.use('/api/loans',        loanRoutes);

// ─── Tạo HTTP Server + Socket.io ──────────────────────────────────────────────
const httpServer = createServer(app);

const io = new SocketServer(httpServer, {
  cors: {
    origin: '*',
    methods: ['GET', 'POST'],
  },
  // Hỗ trợ cả Polling và WebSocket (Flutter Web dùng polling nếu WS bị chặn)
  transports: ['websocket', 'polling'],
});

// Khởi tạo Socket handlers + Cron job giá
initSocket(io);

// Dọn lịch sử giá cũ mỗi ngày
startCleanupJob();

const PORT = process.env.PORT || 5000;

httpServer.listen(PORT, () => {
  console.log(`Server running on port ${PORT} (HTTP + Socket.io)`);
});
