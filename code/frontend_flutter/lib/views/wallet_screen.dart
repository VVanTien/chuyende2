import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/socket_service.dart';
import 'package:frontend_flutter/views/history_screen.dart';
import 'package:frontend_flutter/views/payment_screen.dart';

import 'notification_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  Map<String, dynamic>? _dashboard;
  List<dynamic> _transactions = [];
  bool _isLoading = true;

  // Live: tổng tài sản cập nhật theo giá socket
  double _liveTotalAssets = 0;
  double _liveUnrealizedPnl = 0;

  late void Function(List<PriceTick>) _priceListener;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _priceListener = (List<PriceTick> ticks) {
      if (!mounted || _dashboard == null) return;
      // Tạm cập nhật holdings trong dashboard nếu có
      final holdings = _dashboard!['holdings'] as List<dynamic>? ?? [];
      double totalAssets = (_dashboard!['balance'] as num?)?.toDouble() ?? 0;
      double pnl = 0;
      for (final h in holdings) {
        final symbol = h['symbol'] as String? ?? '';
        final tick = ticks.firstWhere(
          (t) => t.symbol == symbol,
          orElse: () => PriceTick(
            symbol: symbol,
            currentPrice: (h['current_price'] as num?)?.toDouble() ?? 0,
            changePercent: 0,
          ),
        );
        final qty = (h['quantity'] as num?)?.toDouble() ?? 0;
        final avgCost = (h['avg_cost'] as num?)?.toDouble() ?? tick.currentPrice;
        totalAssets += tick.currentPrice * qty;
        pnl += (tick.currentPrice - avgCost) * qty;
      }
      setState(() {
        _liveTotalAssets = totalAssets;
        _liveUnrealizedPnl = pnl;
      });
    };
    SocketService().onPriceUpdate(_priceListener);
  }

  @override
  void dispose() {
    SocketService().removeGlobalListener(_priceListener);
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final dashboardRes = await ApiClient().get('/user/dashboard');
      final txRes = await ApiClient().get('/transactions');
      final dashboard = dashboardRes.data['data'] as Map<String, dynamic>;
      setState(() {
        _dashboard = dashboard;
        _transactions = txRes.data['data'] as List<dynamic>? ?? [];
        _liveTotalAssets = (dashboard['total_assets'] as num?)?.toDouble() ?? 0;
        _liveUnrealizedPnl = (dashboard['unrealized_pnl'] as num?)?.toDouble() ?? 0;
        _isLoading = false;
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF9FAFB),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final dashboard = _dashboard ?? {};
    final pnlPct = dashboard['unrealized_pct']?.toStringAsFixed(2) ?? '0.00';
    final balance = dashboard['balance']?.toStringAsFixed(2) ?? '0.00';
    final invested = dashboard['invested']?.toStringAsFixed(2) ?? '0.00';
    final totalAssets = _liveTotalAssets.toStringAsFixed(2);
    final pnl = _liveUnrealizedPnl.toStringAsFixed(2);

    final isProfit = _liveUnrealizedPnl >= 0;
    final pnlSign = isProfit ? '+' : '';

    // Lấy 3 giao dịch gần nhất
    final recentTxs = _transactions.take(3).map((item) {
      final type = (item['type'] as String?)?.toUpperCase() ?? '';
      final amount = (item['total_amount'] as num?)?.toDouble() ?? 0.0;
      final assetSymbol = item['asset_symbol'] ?? '';
      final date = DateTime.parse(item['createdAt']).toLocal();
      final dateStr = "${date.month}/${date.day}/${date.year} • ${date.hour}:${date.minute.toString().padLeft(2, '0')}";

      bool isPos = false;
      String title = '';
      IconData icon = Icons.receipt;
      Color iconColor = Colors.grey;
      Color iconBg = Colors.grey.shade200;

      if (type == 'DEPOSIT') {
        title = 'Nạp tiền';
        isPos = true;
        icon = Icons.download_rounded;
        iconColor = const Color(0xFF10B981);
        iconBg = const Color(0xFFD1FAE5);
      } else if (type == 'WITHDRAW') {
        title = 'Rút tiền';
        isPos = false;
        icon = Icons.upload_rounded;
        iconColor = const Color(0xFFEF4444);
        iconBg = const Color(0xFFFEE2E2);
      } else if (type == 'BUY') {
        title = 'Mua $assetSymbol';
        isPos = false;
        icon = Icons.shopping_cart_outlined;
        iconColor = const Color(0xFF2563EB);
        iconBg = const Color(0xFFEFF6FF);
      } else {
        title = 'Bán $assetSymbol';
        isPos = true;
        icon = Icons.trending_up;
        iconColor = const Color(0xFF10B981);
        iconBg = const Color(0xFFD1FAE5);
      }

      return {
        'icon': icon,
        'iconColor': iconColor,
        'iconBg': iconBg,
        'title': title,
        'date': dateStr,
        'amount': '${isPos ? '+' : '-'}\$${amount.toStringAsFixed(2)}',
        'isPositive': isPos,
        'status': item['status']?.toString().toUpperCase() ?? 'PENDING',
      };
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── App Bar ────────────────────────────────────
              Container(
                color: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9FAFB),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFF3F4F6)),
                        ),
                        child: const Icon(Icons.arrow_back,
                            color: Color(0xFF374151), size: 18),
                      ),
                    ),
                    const Expanded(
                      child: Center(
                        child: Text(
                          'Ví của tôi',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const NotificationScreen(),
                          ),
                        ),
                      icon: const Icon(Icons.notifications_outlined,
                          color: Color(0xFF374151), size: 22),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Portfolio Value Card ───────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tổng Giá Trị Danh Mục',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '\$$totalAssets',
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Profit/Loss row
                      Row(
                        children: [
                          Icon(isProfit ? Icons.call_made : Icons.call_received,
                              color: isProfit ? const Color(0xFF6EE7B7) : const Color(0xFFFCA5A5), size: 14),
                          const SizedBox(width: 4),
                          Text(
                            '$pnlSign\$$pnl  ($pnlSign$pnlPct%)',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isProfit ? const Color(0xFF6EE7B7) : const Color(0xFFFCA5A5),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Chưa thực hiện',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white38,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Số dư tiền mặt',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white60,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '\$$balance',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                              width: 1,
                              height: 32,
                              color: Colors.white24),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Đang đầu tư',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.white60,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '\$$invested',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Deposit / Withdraw Buttons ─────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PaymentScreen(
                              mode: PaymentMode.deposit,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('Nạp tiền'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const PaymentScreen(
                              mode: PaymentMode.withdraw,
                            ),
                          ),
                        ),
                        icon: const Icon(
                          Icons.call_made,
                          size: 18,
                          color: Color(0xFF374151),
                        ),
                        label: const Text(
                          'Rút tiền',
                          style: TextStyle(
                            color: Color(0xFF374151),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFFE5E7EB)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Recent Activity Header ─────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Hoạt động gần đây',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const HistoryScreen()),
                      ),
                      child: const Text(
                        'Xem tất cả',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ── Activity List ──────────────────────────────
              if (recentTxs.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Center(child: Text("Không có hoạt động gần đây.")),
                )
              else
                ...recentTxs.map((item) => _buildActivityItem(item)),

              const SizedBox(height: 24),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildActivityItem(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: item['iconBg'] as Color,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(item['icon'] as IconData,
                color: item['iconColor'] as Color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['title'],
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item['date'],
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9CA3AF),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item['amount'],
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: item['isPositive']
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFD1FAE5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'HOÀN THÀNH',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF059669),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
