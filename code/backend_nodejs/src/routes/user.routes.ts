import { Router } from 'express';
import {
  getDashboard,
  getProfile,
  updateProfile,
  changePassword,
  getPortfolio,
  getPortfolioHistory,
  getHoldingPerformance,
  getWatchlist,
  addToWatchlist,
  removeFromWatchlist,
  uploadAvatarController,
} from '../controllers/user.controller';
import { protect } from '../middleware/auth.middleware';
import { uploadAvatar } from '../middleware/upload.middleware';

const router = Router();

// Tất cả routes đều yêu cầu xác thực JWT
router.use(protect);

// ── DASHBOARD ─────────────────────────────────────────────────
// GET /api/user/dashboard         → Tổng quan tài khoản + danh mục
router.get('/dashboard', getDashboard);

// ── PROFILE ───────────────────────────────────────────────────
// GET /api/user/profile           → Xem thông tin cá nhân
// PUT /api/user/profile           → Cập nhật thông tin cá nhân
// PUT /api/user/change-password   → Đổi mật khẩu
router.get('/profile',          getProfile);
router.put('/profile',          updateProfile);
router.put('/change-password',  changePassword);

// ── PORTFOLIO ─────────────────────────────────────────────
// GET /api/user/portfolio                        → Danh mục đầu tư (có PnL real-time)
// GET /api/user/portfolio/:symbol/performance   → Biến động giá trị holding theo TG
router.get('/portfolio', getPortfolio);
router.get('/portfolio/history', getPortfolioHistory);
router.get('/portfolio/:symbol/performance', getHoldingPerformance);

// ── WATCHLIST ─────────────────────────────────────────────────
// GET    /api/user/watchlist              → Lấy danh sách theo dõi
// POST   /api/user/watchlist              → Thêm { symbol }
// DELETE /api/user/watchlist/:symbol      → Xoá mã khỏi watchlist
router.get('/watchlist',            getWatchlist);
router.post('/watchlist',           addToWatchlist);
router.delete('/watchlist/:symbol', removeFromWatchlist);

// ── AVATAR ─────────────────────────────────────────────────────
// POST /api/user/avatar    → Upload ảnh đại diện (multipart/form-data)
router.post('/avatar', uploadAvatar, uploadAvatarController);

export default router;
