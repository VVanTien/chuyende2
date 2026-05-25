import { Server as SocketServer } from 'socket.io';
import cron from 'node-cron';
import Asset from '../models/Asset';
import PriceHistory from '../models/PriceHistory';

// ─── Singleton Socket.io instance ────────────────────────────────────────────
let _io: SocketServer | null = null;

export function getIo(): SocketServer {
  if (!_io) throw new Error('Socket.io not initialized. Call initSocket() first.');
  return _io;
}

// ─── Khởi tạo Socket.io ───────────────────────────────────────────────────────
export function initSocket(io: SocketServer): void {
  _io = io;

  io.on('connection', (socket) => {
    console.log(`[Socket] Client connected: ${socket.id}`);

    socket.on('subscribe', (symbol: string) => {
      socket.join(`asset:${symbol.toUpperCase()}`);
      console.log(`[Socket] ${socket.id} subscribed to ${symbol}`);
    });

    socket.on('unsubscribe', (symbol: string) => {
      socket.leave(`asset:${symbol.toUpperCase()}`);
    });

    socket.on('disconnect', () => {
      console.log(`[Socket] Client disconnected: ${socket.id}`);
    });
  });

  startPriceCronJobs(io);
}

// ─── Helper: biến động giá ngẫu nhiên ────────────────────────────────────────
function simulatePriceChange(currentPrice: number, maxPctRange: number): number {
  const isSurge = Math.random() < 0.05; // 5% xác suất đột biến gấp đôi biên
  const maxPct = isSurge ? maxPctRange * 2 : maxPctRange;
  const changePct = (Math.random() * 2 - 1) * maxPct;
  return Math.max(parseFloat((currentPrice * (1 + changePct / 100)).toFixed(2)), 0.01);
}

// ─── Core: Lấy assets → Tính giá mới → Bulk write + Emit ────────────────────
async function tickAndEmit(
  io: SocketServer,
  historyType: '1H' | '1D' | '1W' | '1M',
  maxPctRange: number,           // biên dao động % cho loại này
  resetDailyChange: boolean = false
): Promise<void> {
  try {
    const assets = await Asset.find({ isActive: true }).lean();
    if (assets.length === 0) return;

    const bulkOps: any[] = [];
    const priceHistoryDocs: any[] = [];
    const now = new Date();
    const updates: Array<{ symbol: string; current_price: number; change_percent: number }> = [];

    for (const asset of assets) {
      const newPrice = simulatePriceChange(asset.current_price, maxPctRange);
      const tickChangePct = parseFloat((((newPrice - asset.current_price) / asset.current_price) * 100).toFixed(2));

      // Reset change_percent về 0 khi bắt đầu ngày mới (cho 1D type)
      const accumulatedChange = resetDailyChange
        ? tickChangePct
        : parseFloat(Math.max(-20, Math.min(20, asset.change_percent + tickChangePct)).toFixed(2));

      bulkOps.push({
        updateOne: {
          filter: { _id: asset._id },
          update: { $set: { current_price: newPrice, change_percent: accumulatedChange } },
        },
      });

      priceHistoryDocs.push({
        asset_symbol: asset.symbol,
        price: newPrice,
        timestamp: now,
        type: historyType,
      });

      updates.push({ symbol: asset.symbol, current_price: newPrice, change_percent: accumulatedChange });
    }

    if (bulkOps.length > 0) await Asset.bulkWrite(bulkOps);
    if (priceHistoryDocs.length > 0) await PriceHistory.insertMany(priceHistoryDocs);

    // Broadcast tới TẤT CẢ clients
    io.emit('price_update', updates);

    // Gửi tick riêng theo room symbol
    for (const u of updates) {
      io.to(`asset:${u.symbol}`).emit('price_tick', u);
    }

    console.log(`[CronJob:${historyType}] Updated ${updates.length} assets`);
  } catch (err) {
    console.error(`[CronJob:${historyType}] Error:`, err);
  }
}

// ─── Cron Jobs theo từng timeframe ───────────────────────────────────────────
function startPriceCronJobs(io: SocketServer): void {
  // ── 1H: mỗi 15 giây ─ dao động ±0.5% ──────────────────────────────────────
  // Đây là nguồn cập nhật real-time chính, hiển thị trên chart "1D" (intra-day)
  cron.schedule('*/15 * * * * *', () => tickAndEmit(io, '1H', 0.5));

  // ── 1D: mỗi 2 phút ─ dao động ±1% ──────────────────────────────────────────
  // Tượng trưng cho 1 điểm dữ liệu trong chart "1W" (intra-week)
  cron.schedule('*/2 * * * *', () => tickAndEmit(io, '1D', 1.0));

  // ── 1W: mỗi 10 phút ─ dao động ±2% ─────────────────────────────────────────
  // Tượng trưng cho 1 điểm dữ liệu trong chart "1M" (intra-month)
  cron.schedule('*/10 * * * *', () => tickAndEmit(io, '1W', 2.0));

  // ── 1M: mỗi 30 phút ─ dao động ±3% ─────────────────────────────────────────
  // Tượng trưng cho 1 điểm dữ liệu trong chart "1Y" / "All"
  cron.schedule('*/30 * * * *', () => tickAndEmit(io, '1M', 3.0));

  // ── Reset change_percent hàng ngày lúc 00:00 ────────────────────────────────
  cron.schedule('0 0 * * *', () => tickAndEmit(io, '1D', 1.0, true));

  console.log('[CronJob] Price simulation started: 1H=15s | 1D=2min | 1W=10min | 1M=30min');
}

// ─── Cleanup: Xoá lịch sử cũ theo loại ──────────────────────────────────────
export function startCleanupJob(): void {
  cron.schedule('0 0 * * *', async () => {
    const now = Date.now();
    const rules = [
      { type: '1H', maxAge: 2 * 24 * 60 * 60 * 1000 },   // giữ 2 ngày
      { type: '1D', maxAge: 14 * 24 * 60 * 60 * 1000 },  // giữ 14 ngày
      { type: '1W', maxAge: 90 * 24 * 60 * 60 * 1000 },  // giữ 3 tháng
      { type: '1M', maxAge: 365 * 24 * 60 * 60 * 1000 }, // giữ 1 năm
    ];
    for (const rule of rules) {
      const cutoff = new Date(now - rule.maxAge);
      const result = await PriceHistory.deleteMany({ type: rule.type, timestamp: { $lt: cutoff } });
      console.log(`[Cleanup] ${rule.type}: removed ${result.deletedCount} records`);
    }
  });
}
