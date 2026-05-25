import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/socket_service.dart';
import 'package:frontend_flutter/views/change_password_screen.dart';
import 'package:frontend_flutter/views/edit_profile_screen.dart';
import 'package:frontend_flutter/views/login_screen.dart';
import 'package:frontend_flutter/views/portfolio_screen.dart';
import 'package:frontend_flutter/views/wallet_screen.dart';
import 'package:frontend_flutter/views/watchlist_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Trang Profile / Settings chính — thay thế setting_screen.dart cũ.
/// Không cần truyền profile từ bên ngoài, tự fetch khi khởi động.
class PersonalDetailsScreen extends StatefulWidget {
  const PersonalDetailsScreen({super.key});

  @override
  State<PersonalDetailsScreen> createState() => _PersonalDetailsScreenState();
}

class _PersonalDetailsScreenState extends State<PersonalDetailsScreen> {
  Map<String, dynamic>? _profile;
  Map<String, dynamic>? _dashboard;
  final Map<String, dynamic> _liveHoldings = {};
  bool _isLoading = true;

  late void Function(List<PriceTick>) _priceListener;

  @override
  void initState() {
    super.initState();
    _load();
    _priceListener = (List<PriceTick> ticks) {
      if (!mounted || _liveHoldings.isEmpty) return;
      setState(() {
        for (final tick in ticks) {
          final h = _liveHoldings[tick.symbol];
          if (h != null) {
            final qty = (h['quantity'] as num?)?.toDouble() ?? 0.0;
            _liveHoldings[tick.symbol] = {
              ...h,
              'current_price': tick.currentPrice,
              'market_value': tick.currentPrice * qty,
            };
          }
        }
      });
    };
    SocketService().onPriceUpdate(_priceListener);
  }

  @override
  void dispose() {
    SocketService().removeGlobalListener(_priceListener);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        ApiClient().get('/user/profile'),
        ApiClient().get('/user/dashboard'),
        ApiClient().get('/user/portfolio'),
      ]);
      setState(() {
        _profile   = results[0].data['data'];
        _dashboard = results[1].data['data'];
        
        final holdings = results[2].data['data']['holdings'] as List<dynamic>? ?? [];
        _liveHoldings.clear();
        for (final h in holdings) {
          _liveHoldings[h['symbol'] as String] = Map<String, dynamic>.from(h);
        }

        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Xác nhận đăng xuất',
            style: TextStyle(fontWeight: FontWeight.w800)),
        content:
            const Text('Bạn có chắc muốn đăng xuất khỏi tài khoản không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy bỏ',
                style: TextStyle(color: Color(0xFF6B7280))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Đăng xuất',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    SocketService().disconnect();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final name      = _profile?['name']     ?? 'User';
    final email     = _profile?['email']    ?? '';
    final phone     = _profile?['phone']    ?? '—';
    final location  = _profile?['location'] ?? '—';
    final avatar    = _profile?['avatar']   as String?;

    final balance    = (_dashboard?['balance'] as num?)?.toDouble() ?? 0.0;
    double liveInvestments = 0;
    if (_liveHoldings.isNotEmpty) {
      for (final h in _liveHoldings.values) {
        liveInvestments += (h['market_value'] as num?)?.toDouble() ?? 0.0;
      }
    } else {
      liveInvestments = (_dashboard?['invested'] as num?)?.toDouble() ?? 0.0;
    }
    
    final totalAssets = balance + liveInvestments;

    final avatarUrl = (avatar != null && avatar.isNotEmpty)
        ? '${ApiClient.baseUrl.replaceAll('/api', '')}$avatar'
        : '';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                // ── Header & Profile Summary ──────────────────────
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Tài khoản của tôi', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
                          InkWell(
                            onTap: () async {
                              await Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen(profile: _profile)));
                              _load();
                            },
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                              child: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Row(
                        children: [
                          Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 3),
                                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))],
                                ),
                                child: CircleAvatar(
                                  radius: 40,
                                  backgroundColor: const Color(0xFFE5E7EB),
                                  backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                                  child: avatarUrl.isEmpty ? const Icon(Icons.person, color: Color(0xFF9CA3AF), size: 40) : null,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: InkWell(
                                  onTap: () async {
                                    await Navigator.push(context, MaterialPageRoute(builder: (_) => EditProfileScreen(profile: _profile)));
                                    _load();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                Text(email, style: const TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Account Overview ────────────────────────
                _sectionLabel('TỔNG QUAN TÀI KHOẢN'),
                const SizedBox(height: 8),
                _card([
                  _overviewRow('Số dư tiền mặt', '\$${balance.toStringAsFixed(2)}',
                      const Color(0xFF374151)),
                  const _Divider(),
                  _overviewRow('Đang đầu tư', '\$${liveInvestments.toStringAsFixed(2)}',
                      const Color(0xFFF59E0B)),
                  const _Divider(),
                  _overviewRow('Tổng tài sản', '\$${totalAssets.toStringAsFixed(2)}',
                      const Color(0xFF10B981),
                      bold: true),
                ]),

                const SizedBox(height: 24),

                // ── Contact Info ─────────────────────────────
                _sectionLabel('THÔNG TIN LIÊN HỆ'),
                const SizedBox(height: 8),
                _card([
                  _infoRow(Icons.phone_outlined, 'Điện thoại', phone),
                  const _Divider(),
                  _infoRow(Icons.location_on_outlined, 'Địa chỉ', location),
                ]),

                const SizedBox(height: 24),

                // ── Account Settings ─────────────────────────
                _sectionLabel('CÀI ĐẶT'),
                const SizedBox(height: 8),
                _card([
                  _menuItem(
                    icon: Icons.person_outline,
                    label: 'Chỉnh sửa hồ sơ',
                    iconBg: const Color(0xFFEFF6FF),
                    iconColor: const Color(0xFF2563EB),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              EditProfileScreen(profile: _profile),
                        ),
                      );
                      _load();
                    },
                  ),
                  const _Divider(),
                  _menuItem(
                    icon: Icons.lock_outline,
                    label: 'Đổi mật khẩu',
                    iconBg: const Color(0xFFF0FDF4),
                    iconColor: const Color(0xFF10B981),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ChangePasswordScreen()),
                    ),
                  ),
                  const _Divider(),
                  _menuItem(
                    icon: Icons.pie_chart_outline,
                    label: 'Danh mục đầu tư',
                    iconBg: const Color(0xFFEFF6FF),
                    iconColor: const Color(0xFF2563EB),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PortfolioScreen()),
                    ),
                  ),
                  const _Divider(),
                  _menuItem(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Ví của tôi',
                    iconBg: const Color(0xFFFFF7ED),
                    iconColor: const Color(0xFFF59E0B),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const WalletScreen()),
                    ),
                  ),
                  const _Divider(),
                  _menuItem(
                    icon: Icons.star_outline_rounded,
                    label: 'Danh sách theo dõi',
                    iconBg: const Color(0xFFFFFBEB),
                    iconColor: const Color(0xFFF59E0B),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const WatchlistScreen()),
                    ),
                  ),
                  const _Divider(),
                  _menuItem(
                    icon: Icons.shield_outlined,
                    label: 'Bảo mật',
                    iconBg: const Color(0xFFF5F3FF),
                    iconColor: const Color(0xFF7C3AED),
                    onTap: () => _showComingSoon('Bảo mật'),
                  ),
                  const _Divider(),
                  _menuItem(
                    icon: Icons.settings_outlined,
                    label: 'Cài đặt ứng dụng',
                    iconBg: const Color(0xFFF9FAFB),
                    iconColor: const Color(0xFF6B7280),
                    onTap: () => _showComingSoon('Cài đặt ứng dụng'),
                  ),
                  const _Divider(),
                  _menuItem(
                    icon: Icons.help_outline,
                    label: 'Trợ giúp & Hỗ trợ',
                    isLast: true,
                    iconBg: const Color(0xFFFFF5F5),
                    iconColor: const Color(0xFFEF4444),
                    onTap: () => _showComingSoon('Trợ giúp & Hỗ trợ'),
                  ),
                ]),

                const SizedBox(height: 24),

                // ── Log Out ──────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout,
                          color: Color(0xFFEF4444), size: 20),
                      label: const Text(
                        'Đăng xuất',
                        style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFFFEE2E2)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 32),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature — Coming soon!'),
        backgroundColor: const Color(0xFF374151),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // ── Helpers ─────────────────────────────────────────────────

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xFF9CA3AF),
            letterSpacing: 0.8,
          ),
        ),
      );

  Widget _card(List<Widget> children) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3F4F6)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(children: children),
        ),
      );

  Widget _overviewRow(String label, String value, Color valueColor,
      {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  color: bold
                      ? const Color(0xFF1F2937)
                      : const Color(0xFF6B7280))),
          Text(value,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: bold ? FontWeight.w900 : FontWeight.bold,
                  color: valueColor)),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF2563EB), size: 18),
            const SizedBox(width: 12),
            Text(label,
                style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF9CA3AF),
                    fontWeight: FontWeight.w500)),
            const Spacer(),
            Text(value,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937))),
          ],
        ),
      );

  Widget _menuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color iconBg,
    required Color iconColor,
    bool isLast = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        bottom: isLast ? const Radius.circular(16) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: iconBg, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: iconColor, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1F2937))),
            ),
            const Icon(Icons.chevron_right,
                color: Color(0xFF9CA3AF), size: 22),
          ],
        ),
      ),
    );
  }
}

/// Internal divider helper
class _Divider extends StatelessWidget {
  const _Divider();
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: Color(0xFFF3F4F6));
}
