import { Router } from 'express';
import {
  getSavingsPlans,
  getSavingsPlanById,
  createSavingsPlan,
  withdrawSavingsPlan,
  getDefaultRates,
} from '../controllers/savings.controller';
import { protect } from '../middleware/auth.middleware';

const router = Router();

// Tất cả routes yêu cầu JWT
router.use(protect);

// GET  /api/savings          → Danh sách kế hoạch + overview
// GET  /api/savings/rates    → Bảng lãi suất mặc định theo kỳ hạn
// GET  /api/savings/:id      → Chi tiết 1 kế hoạch
// POST /api/savings          → Tạo kế hoạch mới (trừ ví)
// POST /api/savings/:id/withdraw → Tất toán (đáo hạn / sớm)
router.get('/',              getSavingsPlans);
router.get('/rates',         getDefaultRates);
router.get('/:id',           getSavingsPlanById);
router.post('/',             createSavingsPlan);
router.post('/:id/withdraw', withdrawSavingsPlan);

export default router;
