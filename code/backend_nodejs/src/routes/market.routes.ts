import { Router } from 'express';
import {
  getTrending,
  getAllAssets,
  getAssetDetail,
  getPriceHistory,
  createAsset,
  updateAsset,
  updateAssetPrice,
  deleteAsset,
} from '../controllers/market.controller';

const router = Router();

// ── READ ───────────────────────────────────────────────────────
// GET /api/market/trending           → Danh sách trending (top 10)
// GET /api/market/assets             → Toàn bộ danh sách (có filter/search/page)
// GET /api/market/assets/:symbol     → Chi tiết 1 mã + lịch sử giá
router.get('/trending',                     getTrending);
router.get('/assets',                       getAllAssets);
router.get('/assets/:symbol/history',       getPriceHistory);  // phải đặt TRƯỚC :symbol
router.get('/assets/:symbol',               getAssetDetail);

// ── CREATE ─────────────────────────────────────────────────────
// POST /api/market/assets            → Thêm mã mới
router.post('/assets',           createAsset);

// ── UPDATE ─────────────────────────────────────────────────────
// PUT   /api/market/assets/:symbol         → Cập nhật thông tin đầy đủ
// PATCH /api/market/assets/:symbol/price   → Chỉ cập nhật giá realtime
router.put('/assets/:symbol',          updateAsset);
router.patch('/assets/:symbol/price',  updateAssetPrice);

// ── DELETE ─────────────────────────────────────────────────────
// DELETE /api/market/assets/:symbol  → Soft delete (isActive = false)
router.delete('/assets/:symbol', deleteAsset);

export default router;
