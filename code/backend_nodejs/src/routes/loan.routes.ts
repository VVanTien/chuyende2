import { Router } from 'express';
import {
  getLoans,
  getLoanRates,
  createLoan,
  repayLoan,
} from '../controllers/loan.controller';
import { protect } from '../middleware/auth.middleware';

const router = Router();
router.use(protect);

// GET  /api/loans          → Danh sách khoản vay + overview
// GET  /api/loans/rates    → Bảng lãi suất theo mục đích
// POST /api/loans          → Tạo khoản vay mới (giải ngân vào ví)
// POST /api/loans/:id/repay → Trả một kỳ
router.get('/',             getLoans);
router.get('/rates',        getLoanRates);
router.post('/',            createLoan);
router.post('/:id/repay',   repayLoan);

export default router;
