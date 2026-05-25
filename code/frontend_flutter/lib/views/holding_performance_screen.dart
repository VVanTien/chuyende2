import 'dart:async';
import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/socket_service.dart';
import 'package:frontend_flutter/views/add_transaction_screen.dart';

class HoldingPerformanceScreen extends StatefulWidget {
  final String symbol;

  const HoldingPerformanceScreen({super.key, required this.symbol});

  @override
  State<HoldingPerformanceScreen> createState() =>
      _HoldingPerformanceScreenState();
}

class _HoldingPerformanceScreenState
    extends State<HoldingPerformanceScreen> {
  Map<String, dynamic>? _data;
  bool _isLoading = true;

  // Timeframe: type gửi lên API
  String _selectedType = '1H';

  // Giá live từ socket
  double? _livePrice;
  late void Function(PriceTick) _tickListener;

  @override
  void initState() {
    super.initState();
    _fetchPerformance();
    _tickListener = (PriceTick tick) {
      if (!mounted) return;
      setState(() => _livePrice = tick.currentPrice);
    };
    SocketService().subscribeSymbol(widget.symbol, _tickListener);
  }

  @override
  void dispose() {
    SocketService().unsubscribeSymbol(widget.symbol, _tickListener);
    super.dispose();
  }

  Future<void> _fetchPerformance() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient().get(
        '/user/portfolio/${widget.symbol}/performance',
        queryParameters: {'type': _selectedType, 'limit': '80'},
      );
      setState(() {
        _data = res.data['data'] as Map<String, dynamic>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // ─── Build ───────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _data == null
                ? _buildError()
                : _buildContent(),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bar_chart_outlined,
              size: 64, color: Color(0xFFD1D5DB)),
          const SizedBox(height: 16),
          const Text(
            'Bạn chưa nắm giữ cổ phiếu này',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Mua ${' '}cổ phiếu để xem biến động đầu tư',
            style: TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => AddTransactionScreen(
                  initialSymbol: widget.symbol,
                  initialType: 'BUY',
                ),
              ),
            ),
            icon: const Icon(Icons.add),
            label: Text('Mua ${widget.symbol}'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final d = _data!;
    final qty = (d['quantity'] as num?)?.toDouble() ?? 0;
    final avgCost = (d['avg_cost'] as num?)?.toDouble() ?? 0;
    final invested = (d['invested'] as num?)?.toDouble() ?? 0;
    final apiPrice = (d['current_price'] as num?)?.toDouble() ?? 0;
    final currentPrice = _livePrice ?? apiPrice;
    final marketValue = currentPrice * qty;
    final pnl = marketValue - invested;
    final pnlPct = invested > 0 ? (pnl / invested * 100) : 0.0;
    final isProfit = pnl >= 0;
    final sign = isProfit ? '+' : '';

    final performance = (d['performance'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();

    // Extract values list & labels
    final values = performance
        .map((p) => (p['value'] as num?)?.toDouble() ?? 0.0)
        .toList();
    final labels = performance.map((p) {
      try {
        final dt = DateTime.parse(p['timestamp'] as String).toLocal();
        switch (_selectedType) {
          case '1H':
            return '${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
          case '1D':
            return '${dt.month}/${dt.day}';
          case '1W':
            return '${dt.month}/${dt.day}';
          case '1M':
            return '${dt.month}/${dt.year.toString().substring(2)}';
          default:
            return '';
        }
      } catch (_) {
        return '';
      }
    }).toList();

    return RefreshIndicator(
      onRefresh: _fetchPerformance,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────
            _buildHeader(d['name'] ?? widget.symbol),

            const SizedBox(height: 24),

            // ── Current Value Hero ────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildValueHero(
                marketValue: marketValue,
                pnl: pnl,
                pnlPct: pnlPct,
                isProfit: isProfit,
                sign: sign,
              ),
            ),

            const SizedBox(height: 28),

            // ── Chart ────────────────────────────────
            if (values.length >= 2)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _buildChart(values, labels, invested, isProfit),
              )
            else
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(
                  child: Text(
                    'Chưa có đủ dữ liệu lịch sử.\nGiá sẽ cập nhật sau mỗi 15 giây.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF9CA3AF)),
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // ── Timeframe Selector ────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildTimeframeSelector(),
            ),

            const SizedBox(height: 28),

            // ── Stats Card ────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildStatsCard(
                qty: qty,
                avgCost: avgCost,
                invested: invested,
                currentPrice: currentPrice,
                marketValue: marketValue,
                pnl: pnl,
                pnlPct: pnlPct,
                isProfit: isProfit,
                sign: sign,
              ),
            ),

            const SizedBox(height: 28),

            // ── Action Buttons ────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddTransactionScreen(
                            initialSymbol: widget.symbol,
                            initialType: 'BUY',
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Mua thêm'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddTransactionScreen(
                            initialSymbol: widget.symbol,
                            initialType: 'SELL',
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.trending_up,
                          color: Color(0xFFEF4444)),
                      label: const Text(
                        'Bán',
                        style: TextStyle(color: Color(0xFFEF4444)),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: const BorderSide(color: Color(0xFFEF4444)),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────────
  Widget _buildHeader(String name) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6))),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(50),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFF9FAFB),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back,
                  color: Color(0xFF374151), size: 18),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      widget.symbol,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0E7FF),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'ĐANG NẮM GIỮ',
                        style: TextStyle(
                          color: Color(0xFF4338CA),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  name,
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
          // LIVE indicator
          if (SocketService().isConnected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'TRỰC TIẾP',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ─── Value Hero ───────────────────────────────────────────────
  Widget _buildValueHero({
    required double marketValue,
    required double pnl,
    required double pnlPct,
    required bool isProfit,
    required String sign,
  }) {
    final profitColor =
        isProfit ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Giá trị đầu tư hiện tại',
          style: TextStyle(
              fontSize: 13,
              color: Color(0xFF9CA3AF),
              fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            '\$${marketValue.toStringAsFixed(2)}',
            key: ValueKey(marketValue.toStringAsFixed(2)),
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: Color(0xFF111827),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Icon(
              isProfit ? Icons.arrow_upward : Icons.arrow_downward,
              color: profitColor,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              '$sign\$${pnl.toStringAsFixed(2)}  ($sign${pnlPct.toStringAsFixed(2)}%)',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: profitColor),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: profitColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                isProfit ? 'Lãi chưa thực hiện' : 'Lỗ chưa thực hiện',
                style: TextStyle(
                    fontSize: 10,
                    color: profitColor,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ─── Chart ────────────────────────────────────────────────────
  Widget _buildChart(
      List<double> values, List<String> labels, double invested, bool isProfit) {
    final double minVal =
        values.reduce((a, b) => a < b ? a : b).clamp(0.0, double.infinity);
    final double maxVal = values.reduce((a, b) => a > b ? a : b);
    final double range = (maxVal - minVal).clamp(1.0, double.infinity);

    final double yStep = range / 4;

    // Chọn 6 nhãn X đều nhau
    final total = labels.length;
    final step = (total / 5).ceil().clamp(1, total);
    final xLabels = <String>[];
    for (int i = 0; i < total; i += step) {
      xLabels.add(labels[i]);
    }
    if (xLabels.length < 6 && labels.isNotEmpty) xLabels.add(labels.last);

    final lineColor =
        isProfit ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return SizedBox(
      height: 240,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      // Grid lines
                      Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(
                            5,
                            (_) => const Divider(
                                color: Color(0xFFF3F4F6),
                                height: 1,
                                thickness: 1)),
                      ),
                      // Cost basis dashed line
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _CostBasisPainter(
                              investedValue: invested,
                              minVal: minVal,
                              maxVal: maxVal),
                        ),
                      ),
                      // Value area chart
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _HoldingValuePainter(
                            data: values,
                            lineColor: lineColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: xLabels
                      .map((l) => Text(l,
                          style: const TextStyle(
                              color: Color(0xFF9CA3AF),
                              fontSize: 10,
                              fontWeight: FontWeight.w500)))
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Y axis
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(5, (i) {
              final val = maxVal - i * yStep;
              return Text(
                '\$${val >= 1000 ? '${(val / 1000).toStringAsFixed(1)}k' : val.toStringAsFixed(0)}',
                style: const TextStyle(
                    color: Color(0xFF9CA3AF),
                    fontSize: 10,
                    fontWeight: FontWeight.w500),
              );
            }),
          ),
        ],
      ),
    );
  }

  // ─── Timeframe Selector ───────────────────────────────────────
  Widget _buildTimeframeSelector() {
    const Map<String, String> map = {
      '1D': '1H',
      '1W': '1D',
      '1M': '1W',
      '1Y': '1M',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: map.keys.map((label) {
          final type = map[label]!;
          final isSelected = _selectedType == type;
          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() => _selectedType = type);
                _fetchPerformance();
              },
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 10),
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          )
                        ]
                      : null,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                    color: isSelected
                        ? const Color(0xFF1F2937)
                        : const Color(0xFF9CA3AF),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Stats Card ───────────────────────────────────────────────
  Widget _buildStatsCard({
    required double qty,
    required double avgCost,
    required double invested,
    required double currentPrice,
    required double marketValue,
    required double pnl,
    required double pnlPct,
    required bool isProfit,
    required String sign,
  }) {
    final profitColor =
        isProfit ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tóm tắt đầu tư',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 16),
          _statRow('Cổ phiếu nắm giữ', '${qty.toStringAsFixed(qty % 1 == 0 ? 0 : 4)}'),
          const Divider(color: Color(0xFFE5E7EB), height: 20),
          _statRow('Giá trung bình/Cổ phiếu', '\$${avgCost.toStringAsFixed(2)}'),
          const Divider(color: Color(0xFFE5E7EB), height: 20),
          _statRow('Tổng tiền đầu tư', '\$${invested.toStringAsFixed(2)}'),
          const Divider(color: Color(0xFFE5E7EB), height: 20),
          _statRow('Giá hiện tại', '\$${currentPrice.toStringAsFixed(2)}',
              isLive: true),
          const Divider(color: Color(0xFFE5E7EB), height: 20),
          _statRow('Giá trị thị trường', '\$${marketValue.toStringAsFixed(2)}'),
          const Divider(color: Color(0xFFE5E7EB), height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Lãi/Lỗ chưa thực hiện',
                  style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF6B7280),
                      fontWeight: FontWeight.w500)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$sign\$${pnl.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: profitColor,
                    ),
                  ),
                  Text(
                    '$sign${pnlPct.toStringAsFixed(2)}%',
                    style: TextStyle(
                        fontSize: 12,
                        color: profitColor,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statRow(String label, String value, {bool isLive = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500)),
            if (isLive) ...[
              const SizedBox(width: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text('TRỰC TIẾP',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            value,
            key: ValueKey(value),
            style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF111827)),
          ),
        ),
      ],
    );
  }
}

// ─── Custom Painters ──────────────────────────────────────────

/// Vẽ đường dashed tham chiếu "Cost Basis" (tổng tiền đã đầu tư)
class _CostBasisPainter extends CustomPainter {
  final double investedValue;
  final double minVal;
  final double maxVal;

  const _CostBasisPainter(
      {required this.investedValue,
      required this.minVal,
      required this.maxVal});

  @override
  void paint(Canvas canvas, Size size) {
    final range = (maxVal - minVal).clamp(1.0, double.infinity);
    final y = size.height - ((investedValue - minVal) / range) * size.height;

    final paint = Paint()
      ..color = const Color(0xFF9CA3AF).withOpacity(0.5)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    const dashWidth = 8.0;
    const dashSpace = 5.0;
    double startX = 0;
    while (startX < size.width) {
      canvas.drawLine(
          Offset(startX, y), Offset(startX + dashWidth, y), paint);
      startX += dashWidth + dashSpace;
    }

    // Label "Cost Basis"
    final tp = TextPainter(
      text: const TextSpan(
        text: 'Giá vốn',
        style: TextStyle(
            color: Color(0xFF9CA3AF),
            fontSize: 9,
            fontWeight: FontWeight.w500),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(4, y - 14));
  }

  @override
  bool shouldRepaint(covariant _CostBasisPainter old) =>
      old.investedValue != investedValue;
}

/// Vẽ đường giá trị holding + fill gradient
class _HoldingValuePainter extends CustomPainter {
  final List<double> data;
  final Color lineColor;

  const _HoldingValuePainter({required this.data, required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    double min = data.reduce((a, b) => a < b ? a : b);
    double max = data.reduce((a, b) => a > b ? a : b);
    double range = (max - min).clamp(0.01, double.infinity);
    min -= range * 0.05;
    max += range * 0.05;
    range = max - min;

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    final stepX = size.width / (data.length - 1);

    for (int i = 0; i < data.length; i++) {
      final x = i * stepX;
      final y = size.height - ((data[i] - min) / range) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevY =
            size.height - ((data[i - 1] - min) / range) * size.height;
        final cpX = prevX + (x - prevX) / 2;
        path.cubicTo(cpX, prevY, cpX, y, x, y);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [lineColor.withOpacity(0.2), lineColor.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    // Dot tại điểm cuối
    final lastX = (data.length - 1) * stepX;
    final lastY =
        size.height - ((data.last - min) / range) * size.height;
    canvas.drawCircle(
        Offset(lastX, lastY),
        5,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.fill);
    canvas.drawCircle(
        Offset(lastX, lastY),
        5,
        Paint()
          ..color = Colors.white
          ..strokeWidth = 2
          ..style = PaintingStyle.stroke);
  }

  @override
  bool shouldRepaint(covariant _HoldingValuePainter old) =>
      old.data != data;
}
