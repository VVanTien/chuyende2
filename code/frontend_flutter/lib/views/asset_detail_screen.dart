import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/socket_service.dart';
import 'package:frontend_flutter/views/widget/custom_chart.dart';
import 'dart:async';
import 'add_transaction_screen.dart';

class AssetDetailScreen extends StatefulWidget {
  final String symbol;

  const AssetDetailScreen({super.key, required this.symbol});

  @override
  State<AssetDetailScreen> createState() => _AssetDetailScreenState();
}

class _AssetDetailScreenState extends State<AssetDetailScreen> {
  Map<String, dynamic>? _asset;
  bool _isLoading = true;
  bool _isInWatchlist = false;

  // Giá real-time từ Socket.io
  double? _livePrice;
  double? _liveChangePct;

  // Timeframe đang chọn cho chart
  String _selectedTimeframe = '1H'; // mặc định 1D view (data type 1H)

  late void Function(PriceTick) _tickListener;
  final StreamController<double> _priceStreamController =
      StreamController.broadcast();

  @override
  void initState() {
    super.initState();
    _fetchAssetDetail();

    _tickListener = (PriceTick tick) {
      if (!mounted) return;
      setState(() {
        _livePrice = tick.currentPrice;
        _liveChangePct = tick.changePercent;
      });
      _priceStreamController.add(tick.currentPrice);
    };
    // Subscribe riêng theo symbol để nhận tick nhanh hơn
    SocketService().subscribeSymbol(widget.symbol, _tickListener);
  }

  @override
  void dispose() {
    SocketService().unsubscribeSymbol(widget.symbol, _tickListener);
    _priceStreamController.close();
    super.dispose();
  }

  Future<void> _fetchAssetDetail() async {
    try {
      final res = await ApiClient().get('/market/assets/${widget.symbol}');
      
      // Đồng thời check watchlist để biết user có đang theo dõi mã này không
      bool inWatchlist = false;
      try {
        final wlRes = await ApiClient().get('/user/watchlist');
        final wlData = wlRes.data['data'] as List<dynamic>;
        inWatchlist = wlData.any((item) => 
            (item['symbol'] as String).toUpperCase() == widget.symbol.toUpperCase());
      } catch (_) {}

      setState(() {
        _asset = res.data['data'] as Map<String, dynamic>;
        _isInWatchlist = inWatchlist;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_asset == null) {
      return const Scaffold(
        body: Center(child: Text('Không tải được dữ liệu')),
      );
    }

    final asset = _asset!;
    final name = asset['name'] ?? widget.symbol;

    // Ưu tiên giá real-time nếu đã nhận, fallback về giá từ API
    final currentPrice =
        _livePrice ?? (asset['current_price'] as num?)?.toDouble() ?? 0.0;
    final changePct =
        _liveChangePct ?? (asset['change_percent'] as num?)?.toDouble() ?? 0.0;

    final volume = asset['volume'];
    final high52w = asset['high_52w'];
    final low52w = asset['low_52w'];
    final marketCap = asset['market_cap'];
    final description = asset['description'] as String?;

    final isPositive = changePct >= 0;
    final sign = isPositive ? '+' : '';
    final openPrice = currentPrice / (1 + changePct / 100);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────
              _buildHeader(context, widget.symbol, name, asset),

              const SizedBox(height: 32),

              // ── Price Section (cập nhật real-time) ───────
              Center(
                child: Column(
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 350),
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      child: Text(
                        '\$${currentPrice.toStringAsFixed(2)}',
                        key: ValueKey(currentPrice.toStringAsFixed(2)),
                        style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF111827),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isPositive ? Icons.call_made : Icons.call_received,
                          color: isPositive
                              ? const Color(0xFF10B981)
                              : Colors.red,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$sign${changePct.toStringAsFixed(2)}% Hôm nay',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: isPositive
                                ? const Color(0xFF10B981)
                                : Colors.red,
                          ),
                        ),
                        // Chấm xanh báo đang live
                        if (SocketService().isConnected) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Text(
                            'LIVE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF10B981),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // ── Chart (dữ liệu thật từ BE, realtime)
              CustomChart(
                symbol: widget.symbol,
                timeframe: _selectedTimeframe,
                livePriceStream: _priceStreamController.stream,
              ),

              const SizedBox(height: 24),

              // ── Timeframe Selector (có state) ───────────────────────
              _buildTimeframeSelector(),

              const SizedBox(height: 32),

              // ── Key Statistics ────────────────────────────
              const Text(
                "Thông số chính",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937),
                ),
              ),
              const SizedBox(height: 16),
              _buildStatisticsGrid(
                openPrice: openPrice,
                high52w: high52w,
                low52w: low52w,
                volume: volume,
                marketCap: marketCap,
              ),

              // ── Description ───────────────────────────────
              if (description != null && description.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  'Về tài sản',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6B7280),
                    height: 1.6,
                  ),
                ),
              ],

              const SizedBox(height: 48),

              // ── Buy / Sell Buttons ────────────────────────
              _buildActionButtons(context, widget.symbol),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    String symbol,
    String name,
    Map<String, dynamic> asset,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF9FAFB),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back,
              color: Color(0xFF374151),
              size: 20,
            ),
            onPressed: () {
              if (Navigator.canPop(context)) Navigator.pop(context);
            },
          ),
        ),
        Column(
          children: [
            Text(
              symbol,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F2937),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
        Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF9FAFB),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            icon: Icon(
              _isInWatchlist ? Icons.star : Icons.star_border,
              color: _isInWatchlist ? const Color(0xFFF59E0B) : const Color(0xFF374151),
              size: 20,
            ),
            onPressed: () async {
              try {
                if (_isInWatchlist) {
                  // Xóa khỏi watchlist
                  await ApiClient().delete('/user/watchlist/$symbol');
                  setState(() => _isInWatchlist = false);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Đã xóa $symbol khỏi Watchlist'),
                        backgroundColor: const Color(0xFF6B7280),
                      ),
                    );
                  }
                } else {
                  // Thêm vào watchlist
                  await ApiClient().post(
                    '/user/watchlist',
                    data: {'symbol': symbol},
                  );
                  setState(() => _isInWatchlist = true);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Đã thêm $symbol vào Watchlist!'),
                        backgroundColor: const Color(0xFF10B981),
                      ),
                    );
                  }
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Có lỗi xảy ra, vui lòng thử lại!'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTimeframeSelector() {
    // label hiển thị → type PriceHistory
    const Map<String, String> timeframeMap = {
      '1D': '1H', // intra-day dùng data 1H
      '1W': '1D', // intra-week dùng data 1D
      '1M': '1W', // intra-month dùng data 1W
      '1Y': '1M', // intra-year dùng data 1M
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: timeframeMap.keys.map((label) {
          final type = timeframeMap[label]!;
          final isSelected = _selectedTimeframe == type;

          return Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedTimeframe = type),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 10),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                // Luôn có background (dù trong suốt) để Flutter Web nhận được hit test
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected
                        ? const Color(0xFF1F2937)
                        : const Color(0xFF9CA3AF),
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStatisticsGrid({
    required double openPrice,
    dynamic high52w,
    dynamic low52w,
    dynamic volume,
    dynamic marketCap,
  }) {
    String fmt(dynamic val, {bool isCurrency = true, bool isVolume = false}) {
      if (val == null) return 'N/A';
      final num v = val is num ? val : double.tryParse(val.toString()) ?? 0;
      if (isVolume) {
        if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
        if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
        return v.toStringAsFixed(0);
      }
      if (isCurrency) return '\$${v.toStringAsFixed(2)}';
      return v.toString();
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildStatCard("Mở cửa", fmt(openPrice))),
            const SizedBox(width: 16),
            Expanded(child: _buildStatCard("Cao 52T", fmt(high52w))),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildStatCard("Thấp 52T", fmt(low52w))),
            const SizedBox(width: 16),
            Expanded(child: _buildStatCard("KL", fmt(volume, isVolume: true))),
          ],
        ),
        if (marketCap != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard("Vốn hóa", () {
                  final v = (marketCap as num).toDouble();
                  if (v >= 1e12) return '\$${(v / 1e12).toStringAsFixed(2)}T';
                  if (v >= 1e9) return '\$${(v / 1e9).toStringAsFixed(2)}B';
                  if (v >= 1e6) return '\$${(v / 1e6).toStringAsFixed(2)}M';
                  return '\$$v';
                }()),
              ),
              const SizedBox(width: 16),
              const Expanded(child: SizedBox()),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF9CA3AF),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1F2937),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, String symbol) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddTransactionScreen(
                  initialSymbol: symbol,
                  initialType: 'BUY',
                ),
              ),
            ),
            child: Text(
              'Mua $symbol',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18),
              side: const BorderSide(color: Color(0xFFEF4444), width: 1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              backgroundColor: const Color(0xFFFFF5F5),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddTransactionScreen(
                  initialSymbol: symbol,
                  initialType: 'SELL',
                ),
              ),
            ),
            child: Text(
              'Bán $symbol',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Color(0xFFEF4444),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
