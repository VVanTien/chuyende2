import 'dart:async';
import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/socket_service.dart';
import 'package:frontend_flutter/views/add_transaction_screen.dart';
import 'package:frontend_flutter/views/notification_screen.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';
import 'package:frontend_flutter/views/widget/custom_chart.dart';
import 'package:frontend_flutter/views/portfolio_screen.dart';
import 'package:frontend_flutter/views/history_screen.dart';

class HomeScreen extends StatefulWidget {
  final Function(int) navigateToPortfolio;

  const HomeScreen({super.key, required this.navigateToPortfolio});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _data;
  bool _isLoading = true;

  // Map symbol → {current_price, pnl_pct, pnl}
  final Map<String, Map<String, dynamic>> _liveHoldings = {};

  late void Function(List<PriceTick>) _priceListener;
  final StreamController<double> _chartStreamController = StreamController<double>.broadcast();

  @override
  void initState() {
    super.initState();
    _fetchDashboard();
    _setupSocketListener();
  }

  Future<void> _fetchDashboard() async {
    try {
      final res = await ApiClient().get('/user/dashboard');
      final data = res.data['data'] as Map<String, dynamic>;
      setState(() {
        _data = data;
        _isLoading = false;
        // Khởi tạo liveHoldings từ API
        final holdings = data['holdings'] as List<dynamic>? ?? [];
        for (final h in holdings) {
          _liveHoldings[h['symbol'] as String] = Map<String, dynamic>.from(h);
        }
      });
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  void _setupSocketListener() {
    _priceListener = (List<PriceTick> ticks) {
      if (!mounted || _liveHoldings.isEmpty) return;
      setState(() {
        for (final tick in ticks) {
          final holding = _liveHoldings[tick.symbol];
          if (holding != null) {
            final qty = (holding['quantity'] as num?)?.toDouble() ?? 0.0;
            final avgCost = (holding['avg_price'] as num?)?.toDouble() ?? tick.currentPrice;
            final newPnl = (tick.currentPrice - avgCost) * qty;
            final newPnlPct = avgCost > 0
                ? ((tick.currentPrice - avgCost) / avgCost * 100)
                : 0.0;

            _liveHoldings[tick.symbol] = {
              ...holding,
              'current_price': tick.currentPrice,
              'pnl': double.parse(newPnl.toStringAsFixed(2)),
              'pnl_pct': double.parse(newPnlPct.toStringAsFixed(2)),
            };
          }
        }

        // Tính lại tổng tài sản để cập nhật chart real-time
        final dataBalance = (_data?['balance'] as num?)?.toDouble() ?? 0.0;
        double liveTotalAssets = dataBalance;
        for (final h in _liveHoldings.values) {
          final price = (h['current_price'] as num?)?.toDouble() ?? 0.0;
          final qty = (h['quantity'] as num?)?.toDouble() ?? 0.0;
          liveTotalAssets += price * qty;
        }

        // Đẩy giá trị tổng tài sản mới vào chart stream
        _chartStreamController.add(liveTotalAssets);
      });
    };
    SocketService().onPriceUpdate(_priceListener);
  }

  @override
  void dispose() {
    SocketService().removeGlobalListener(_priceListener);
    _chartStreamController.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final data = _data ?? {};
    final name = data['name'] ?? 'User';
    final avatar = data['avatar'] as String?;

    // Tính live total assets & PnL từ holdings đang cập nhật real-time
    final holdings = _liveHoldings.values.toList();
    double liveTotalAssets = (data['balance'] as num?)?.toDouble() ?? 0.0;
    double liveUnrealizedPnl = 0.0;
    for (final h in holdings) {
      final price = (h['current_price'] as num?)?.toDouble() ?? 0.0;
      final qty = (h['quantity'] as num?)?.toDouble() ?? 0.0;
      liveTotalAssets += price * qty;
      liveUnrealizedPnl += (h['pnl'] as num?)?.toDouble() ?? 0.0;
    }
    final invested = (data['invested'] as num?)?.toDouble() ?? 0.0;
    final liveUnrealizedPct = invested > 0
        ? (liveUnrealizedPnl / invested * 100)
        : 0.0;

    final isProfit = liveUnrealizedPnl >= 0;
    final pnlSign = isProfit ? '+' : '';

    final avatarUrl = (avatar != null && avatar.isNotEmpty)
        ? (avatar.startsWith('http') ? avatar : '${ApiClient.baseUrl.replaceAll('/api', '')}$avatar')
        : '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchDashboard,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ── Header ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFE2E8F0), width: 2),
                            ),
                            child: CircleAvatar(
                              radius: 24,
                              backgroundColor: const Color(0xFFF1F5F9),
                              backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
                              child: avatarUrl.isEmpty ? const Icon(Icons.person, color: Color(0xFF94A3B8)) : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Xin chào,',
                                style: TextStyle(color: Color(0xFF64748B), fontSize: 13, fontWeight: FontWeight.w500),
                              ),
                              Text(
                                name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          if (SocketService().isConnected)
                            Container(
                              width: 8, height: 8,
                              margin: const EdgeInsets.only(right: 12),
                              decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
                            ),
                          InkWell(
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationScreen())),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 4, offset: const Offset(0, 2))],
                              ),
                              child: const Icon(Icons.notifications_none_rounded, color: Color(0xFF334155), size: 22),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // ── Portfolio Hero Card ──
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                      BoxShadow(
                        color: Colors.black.withOpacity(0.02),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tổng Giá Trị Danh Mục',
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          '\$${liveTotalAssets.toStringAsFixed(2)}',
                          key: ValueKey(liveTotalAssets.toStringAsFixed(2)),
                          style: const TextStyle(color: Color(0xFF0F172A), fontSize: 36, fontWeight: FontWeight.w900, letterSpacing: -1),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: isProfit ? const Color(0xFF10B981).withOpacity(0.15) : const Color(0xFFEF4444).withOpacity(0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(isProfit ? Icons.trending_up_rounded : Icons.trending_down_rounded, color: isProfit ? const Color(0xFF10B981) : const Color(0xFFEF4444), size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  '$pnlSign\$${liveUnrealizedPnl.toStringAsFixed(2)} ($pnlSign${liveUnrealizedPct.toStringAsFixed(2)}%)',
                                  style: TextStyle(color: isProfit ? const Color(0xFF10B981) : const Color(0xFFEF4444), fontWeight: FontWeight.w700, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const Text('Hôm nay', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500)),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        height: 140,
                        child: CustomChart(isPortfolio: true, livePriceStream: _chartStreamController.stream, isDark: false),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Quick Actions ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildQuickAction(context, icon: Icons.add_rounded, label: 'Giao dịch', color: const Color(0xFF2563EB), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddTransactionScreen()))),
                      _buildQuickAction(context, icon: Icons.pie_chart_rounded, label: 'Danh mục', color: const Color(0xFF8B5CF6), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PortfolioScreen()))),
                      _buildQuickAction(context, icon: Icons.explore_rounded, label: 'Khám phá', color: const Color(0xFFF59E0B), onTap: () => widget.navigateToPortfolio(2)),
                      _buildQuickAction(context, icon: Icons.history_rounded, label: 'Lịch sử', color: const Color(0xFF10B981), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()))),
                    ],
                  ),
                ),
              ),

              // ── My Holdings Header ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Danh mục của tôi',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                      ),
                      InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PortfolioScreen())),
                        child: Text(
                          'Xem tất cả',
                          style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.w700, fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Holdings List ──
              if (holdings.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: Text("Bạn chưa sở hữu tài sản nào.", style: TextStyle(color: Color(0xFF94A3B8), fontSize: 15)),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final h = holdings[index];
                        final pnl = (h['pnl'] as num?)?.toDouble() ?? 0.0;
                        final pnlPct = (h['pnl_pct'] as num?)?.toDouble() ?? 0.0;
                        final price = (h['current_price'] as num?)?.toDouble() ?? 0.0;
                        final isPos = pnl >= 0;
                        final sign = isPos ? '+' : '';
                        final symbol = h['symbol'] as String? ?? '';

                        return CustomCard(
                          key: ValueKey('$symbol-${price.toStringAsFixed(2)}'),
                          isHaveBottom: false,
                          initials: symbol.length >= 2 ? symbol.substring(0, 2) : symbol,
                          title: symbol,
                          subtitle: h['name'] as String? ?? '',
                          price: '\$${price.toStringAsFixed(2)}',
                          profit: '$sign${pnlPct.toStringAsFixed(2)}%',
                          isPositive: isPos,
                        );
                      },
                      childCount: holdings.length > 5 ? 5 : holdings.length,
                    ),
                  ),
                ),

              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickAction(BuildContext context, {required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(color: Color(0xFF475569), fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
