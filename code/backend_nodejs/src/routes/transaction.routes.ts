import { Router } from 'express';
import {
  getTransactions,
  getTransactionStats,
  getTransactionById,
  buyAsset,
  sellAsset,
  deposit,
  withdraw,
} from '../controllers/transaction.controller';
import { protect } from '../middleware/auth.middleware';

const router = Router();

// Tất cả routes đều yêu cầu xác thực JWT
router.use(protect);

// ── READ ───────────────────────────────────────────────────────
// GET  /api/transactions          → Lịch sử giao dịch (?type, ?page, ?limit)
// GET  /api/transactions/stats    → Thống kê BUY/SELL theo ngày (?days=30)
// GET  /api/transactions/:id      → Chi tiết 1 giao dịch
router.get('/',       getTransactions);
router.get('/stats',  getTransactionStats);
router.get('/:id',    getTransactionById);

// ── INVESTMENT ─────────────────────────────────────────────────
// POST /api/transactions/buy      → Mua cổ phiếu
// POST /api/transactions/sell     → Bán cổ phiếu
router.post('/buy',  buyAsset);
router.post('/sell', sellAsset);

// ── WALLET ─────────────────────────────────────────────────────
// POST /api/transactions/deposit  → Nạp tiền
// POST /api/transactions/withdraw → Rút tiền
router.post('/deposit',  deposit);
router.post('/withdraw', withdraw);

export default router;
