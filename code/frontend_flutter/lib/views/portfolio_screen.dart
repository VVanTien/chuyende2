import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/socket_service.dart';
import 'package:frontend_flutter/views/asset_detail_screen.dart';
import 'package:frontend_flutter/views/holding_performance_screen.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';

class PortfolioScreen extends StatefulWidget {
  const PortfolioScreen({super.key});

  @override
  State<PortfolioScreen> createState() => _PortfolioScreenState();
}

class _PortfolioScreenState extends State<PortfolioScreen> {
  Map<String, dynamic>? _data;
  bool _isLoading = true;

  // Holdings map: symbol → holding data (giá cập nhật theo socket)
  final Map<String, Map<String, dynamic>> _liveHoldings = {};

  late void Function(List<PriceTick>) _priceListener;

  @override
  void initState() {
    super.initState();
    _fetchPortfolio();
    _priceListener = (List<PriceTick> ticks) {
      if (!mounted || _liveHoldings.isEmpty) return;
      setState(() {
        for (final tick in ticks) {
          final h = _liveHoldings[tick.symbol];
          if (h == null) continue;
          final qty = (h['quantity'] as num?)?.toDouble() ?? 0.0;
          final avgCost = (h['avg_price'] as num?)?.toDouble() ?? tick.currentPrice;
          final marketValue = tick.currentPrice * qty;
          final pnl = (tick.currentPrice - avgCost) * qty;

          _liveHoldings[tick.symbol] = {
            ...h,
            'current_price': tick.currentPrice,
            'market_value': double.parse(marketValue.toStringAsFixed(2)),
            'pnl': double.parse(pnl.toStringAsFixed(2)),
          };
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

  Future<void> _fetchPortfolio() async {
    try {
      final res = await ApiClient().get('/user/portfolio');
      final data = res.data['data'] as Map<String, dynamic>;
      final holdings = data['holdings'] as List<dynamic>? ?? [];

      setState(() {
        _data = data;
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Tính live values từ holdings đang update real-time
    double liveCurrentValue = 0;
    double livePnl = 0;
    final holdings = _liveHoldings.values.toList();
    for (final h in holdings) {
      liveCurrentValue += (h['market_value'] as num?)?.toDouble() ?? 0.0;
      livePnl += (h['pnl'] as num?)?.toDouble() ?? 0.0;
    }
    final isProfit = livePnl >= 0;
    final pnlSign = isProfit ? '+' : '';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchPortfolio,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // ── Header with Back Button ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFFE2E8F0)),
                              ),
                              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Color(0xFF334155)),
                            ),
                          ),
                          const SizedBox(width: 16),
                          const Text(
                            'Danh mục của tôi',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.5,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      if (SocketService().isConnected)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFF10B981).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.circle, size: 8, color: Color(0xFF10B981)),
                              SizedBox(width: 4),
                              Text('LIVE', style: TextStyle(color: Color(0xFF10B981), fontSize: 10, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // ── Hero Summary Card ──
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0F172A), Color(0xFF1E293B)], // Premium dark theme
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0F172A).withOpacity(0.2),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -30,
                        top: -20,
                        child: Icon(Icons.pie_chart_rounded, size: 120, color: Colors.white.withOpacity(0.05)),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'TỔNG GIÁ TRỊ',
                            style: TextStyle(color: Color(0xFF94A3B8), fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.5),
                          ),
                          const SizedBox(height: 8),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: Text(
                              '\$${liveCurrentValue.toStringAsFixed(2)}',
                              key: ValueKey(liveCurrentValue.toStringAsFixed(2)),
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Tổng lãi / lỗ',
                                  style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 300),
                                  child: Row(
                                    key: ValueKey(livePnl.toStringAsFixed(2)),
                                    children: [
                                      Icon(
                                        isProfit ? Icons.trending_up_rounded : Icons.trending_down_rounded,
                                        color: isProfit ? const Color(0xFF34D399) : const Color(0xFFF87171),
                                        size: 18,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '$pnlSign\$${livePnl.abs().toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: isProfit ? const Color(0xFF34D399) : const Color(0xFFF87171),
                                        ),
                                      ),
                                    ],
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

              // ── Holdings Header ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tài sản của bạn',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1E293B)),
                      ),
                      Text(
                        '${holdings.length} mã',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              ),

              // ── Holdings List ──
              if (holdings.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(40.0),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.inventory_2_outlined, size: 48, color: Color(0xFFCBD5E1)),
                          SizedBox(height: 16),
                          Text("Danh mục đầu tư của bạn đang trống.", style: TextStyle(color: Color(0xFF94A3B8), fontSize: 16, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final h = holdings[index];
                        return _buildHoldingItem(h);
                      },
                      childCount: holdings.length,
                    ),
                  ),
                ),
                
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHoldingItem(Map<String, dynamic> h) {
    final pnl = (h['pnl'] as num?)?.toDouble() ?? 0.0;
    final isPos = pnl >= 0;
    final sign = isPos ? '+' : '';
    final symbol = h['symbol'] as String? ?? '';
    final qty = (h['quantity'] as num?)?.toDouble() ?? 0.0;
    final avgCost = (h['avg_price'] as num?)?.toDouble() ?? 0.0;
    final marketValue = (h['market_value'] as num?)?.toDouble() ?? 0.0;
    final currentPrice = (h['current_price'] as num?)?.toDouble() ?? 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => HoldingPerformanceScreen(symbol: symbol),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Icon
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: Text(
                      symbol.length >= 2 ? symbol.substring(0, 2).toUpperCase() : symbol.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF334155)),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        symbol,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$qty Cổ phần • Giá TB \$${avgCost.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                
                // Values
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Text(
                        '\$${marketValue.toStringAsFixed(2)}',
                        key: ValueKey(marketValue.toStringAsFixed(2)),
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0F172A)),
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        key: ValueKey(pnl.toStringAsFixed(2)),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: (isPos ? const Color(0xFF10B981) : const Color(0xFFEF4444)).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '$sign\$${pnl.abs().toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                            color: isPos ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}