import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'dart:async';

/// Widget chart có thể nhận dữ liệu thực từ BE hoặc dùng mock
class CustomChart extends StatefulWidget {
  /// Symbol để fetch lịch sử giá (nếu null → dùng mock data)
  final String? symbol;

  /// Timeframe: '1H', '1D', '1W', '1M' (khớp với PriceHistory.type)
  final String timeframe;

  /// Callback khi có giá realtime mới (optional)
  final Stream<double>? livePriceStream;
  final bool isDark;
  final bool isPortfolio;

  const CustomChart({
    super.key,
    this.symbol,
    this.timeframe = '1H',
    this.livePriceStream,
    this.isDark = false,
    this.isPortfolio = false,
  });

  @override
  State<CustomChart> createState() => _CustomChartState();
}

class _CustomChartState extends State<CustomChart> {
  List<double> _prices = [];
  List<String> _labels = [];
  bool _isLoading = true;
  Stream<double>? _liveStream;
  StreamSubscription<double>? _liveSub;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _setupLiveStream();
  }

  @override
  void didUpdateWidget(CustomChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol ||
        oldWidget.timeframe != widget.timeframe ||
        oldWidget.isPortfolio != widget.isPortfolio) {
      _fetchData();
    }
    if (oldWidget.livePriceStream != widget.livePriceStream) {
      _setupLiveStream();
    }
  }

  void _setupLiveStream() {
    _liveSub?.cancel();
    if (widget.livePriceStream != null) {
      _liveSub = widget.livePriceStream!.listen((price) {
        if (_prices.isNotEmpty && price != _prices.last) {
          setState(() {
            _prices = List.from(_prices)..add(price);
            if (_prices.length > 60) {
              _prices = _prices.sublist(_prices.length - 60);
            }
            
            final now = DateTime.now();
            final label = '${now.hour}:${now.minute.toString().padLeft(2, '0')}';
            _labels = List.from(_labels)..add(label);
            if (_labels.length > 60) {
              _labels = _labels.sublist(_labels.length - 60);
            }
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _liveSub?.cancel();
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);

    if (!widget.isPortfolio && (widget.symbol == null || widget.symbol!.isEmpty)) {
      // Không có symbol và không phải portfolio → dùng mock data
      setState(() {
        _prices = [148.7, 149.3, 148.9, 150.0, 149.8, 150.5, 150.3];
        _labels = ['10:00', '11:00', '12:00', '13:00', '14:00', '15:00', 'Now'];
        _isLoading = false;
      });
      return;
    }

    try {
      // Giới hạn số điểm hợp lý theo timeframe
      final limitMap = {'1H': '48', '1D': '30', '1W': '16', '1M': '12'};
      final limit = limitMap[widget.timeframe] ?? '30';

      final endpoint = widget.isPortfolio 
          ? '/user/portfolio/history' 
          : '/market/assets/${widget.symbol}/history';

      final res = await ApiClient().get(
        endpoint,
        queryParameters: {'type': widget.timeframe, 'limit': limit},
      );

      final raw = res.data['data'] as List<dynamic>? ?? [];
      if (raw.isEmpty) {
        setState(() {
          _prices = [];
          _labels = [];
          _isLoading = false;
        });
        return;
      }

      final prices = raw
          .map((e) => (e['price'] as num?)?.toDouble() ?? 0.0)
          .toList();

      // Tạo nhãn trục X từ timestamp
      final labels = raw.map((e) {
        try {
          final dt = DateTime.parse(e['timestamp'] as String).toLocal();
          switch (widget.timeframe) {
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

      setState(() {
        _prices = prices;
        _labels = labels;
        _isLoading = false;
      });
    } catch (_) {
      // Fallback về mock data nếu lỗi
      setState(() {
        _prices = [148.7, 149.3, 148.9, 150.0, 149.8, 150.5, 150.3];
        _labels = ['10:00', '11:00', '12:00', '13:00', '14:00', '15:00', 'Now'];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        height: 220,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (_prices.isEmpty) {
      return SizedBox(
        height: 220,
        child: Center(
          child: Text(
            'Chưa có dữ liệu lịch sử',
            style: TextStyle(color: widget.isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF)),
          ),
        ),
      );
    }

    // Chọn 6 nhãn đều nhau từ danh sách
    final totalLabels = _labels.length;
    final step = (totalLabels / 6).ceil().clamp(1, totalLabels);
    final displayedLabels = <String>[];
    for (int i = 0; i < totalLabels; i += step) {
      displayedLabels.add(_labels[i]);
    }
    if (displayedLabels.length < 6 && _labels.isNotEmpty) {
      displayedLabels.add(_labels.last);
    }

    final double minPrice = _prices.reduce((a, b) => a < b ? a : b);
    final double maxPrice = _prices.reduce((a, b) => a > b ? a : b);
    
    // Add small padding to range to avoid priceRange == 0 making weird steps
    final effectiveMin = minPrice == maxPrice ? minPrice * 0.99 : minPrice;
    final effectiveMax = minPrice == maxPrice ? minPrice * 1.01 : maxPrice;
    final priceRange = effectiveMax - effectiveMin;
    final double yStep = priceRange / 4;

    String formatYLabel(double val) {
      if (val >= 1000000000) return '\$${(val / 1000000000).toStringAsFixed(1)}B';
      if (val >= 1000000) return '\$${(val / 1000000).toStringAsFixed(1)}M';
      if (val >= 1000) return '\$${(val / 1000).toStringAsFixed(1)}K';
      return '\$${val.toStringAsFixed(1)}';
    }

    return SizedBox(
      height: 220,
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
                          (_) => Divider(
                            color: widget.isDark ? Colors.white.withOpacity(0.05) : const Color(0xFFF3F4F6),
                            height: 1,
                            thickness: 1,
                          ),
                        ),
                      ),
                      // Chart curve
                      Positioned.fill(
                        child: CustomPaint(
                          painter: SimpleChartPainter(data: _prices),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // X axis labels
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: displayedLabels
                      .map(
                        (l) => Text(
                          l,
                          style: TextStyle(
                            color: widget.isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF),
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Y axis labels (high → low)
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(5, (i) {
              final val = effectiveMax - i * yStep;
              return Text(
                formatYLabel(val),
                style: TextStyle(
                  color: widget.isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class SimpleChartPainter extends CustomPainter {
  final List<double> data;

  const SimpleChartPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    double min = data.reduce((a, b) => a < b ? a : b);
    double max = data.reduce((a, b) => a > b ? a : b);
    double range = (max - min).clamp(0.01, double.infinity);

    // Padding nhỏ để đường không bị cắt
    min -= range * 0.05;
    max += range * 0.05;
    range = max - min;

    final bool isPositive = data.last >= data.first;
    final Color lineColor = isPositive
        ? const Color(0xFF10B981)
        : const Color(0xFFEF4444);
    final Color fillStart = isPositive
        ? const Color(0xFF10B981)
        : const Color(0xFFEF4444);

    final Paint linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final Path path = Path();
    final double stepX = size.width / (data.length - 1);

    for (int i = 0; i < data.length; i++) {
      final double x = i * stepX;
      final double y = size.height - ((data[i] - min) / range) * size.height;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        final double prevX = (i - 1) * stepX;
        final double prevY =
            size.height - ((data[i - 1] - min) / range) * size.height;
        final double cpX = prevX + (x - prevX) / 2;
        path.cubicTo(cpX, prevY, cpX, y, x, y);
      }
    }

    final Path fillPath = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    final Paint fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [fillStart.withOpacity(0.15), fillStart.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant SimpleChartPainter old) => old.data != data;
}
