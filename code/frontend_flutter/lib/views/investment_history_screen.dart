import 'dart:math';
import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';

class InvestmentHistoryScreen extends StatefulWidget {
  const InvestmentHistoryScreen({super.key});

  @override
  State<InvestmentHistoryScreen> createState() =>
      _InvestmentHistoryScreenState();
}

class _InvestmentHistoryScreenState extends State<InvestmentHistoryScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _data;
  int _selectedDays = 30;
  String _chartMode = 'amount'; // 'amount' | 'count'

  final List<Map<String, dynamic>> _dayOptions = [
    {'label': '7N',  'value': 7},
    {'label': '14N', 'value': 14},
    {'label': '30N', 'value': 30},
    {'label': '90N', 'value': 90},
  ];

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient().get(
        '/transactions/stats',
        queryParameters: {'days': _selectedDays.toString()},
      );
      setState(() {
        _data = res.data['data'] as Map<String, dynamic>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _data == null
                      ? _buildEmpty()
                      : _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          InkWell(
            onTap: () => Navigator.pop(context),
            borderRadius: BorderRadius.circular(50),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                  color: Color(0xFFF3F4F6), shape: BoxShape.circle),
              child: const Icon(Icons.arrow_back,
                  size: 18, color: Color(0xFF374151)),
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Lịch sử đầu tư',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF111827))),
                Text('Hoạt động mua bán theo thời gian',
                    style:
                        TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
              ],
            ),
          ),
          // Reload button
          InkWell(
            onTap: _fetchStats,
            borderRadius: BorderRadius.circular(50),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                  color: Color(0xFFF3F4F6), shape: BoxShape.circle),
              child: const Icon(Icons.refresh,
                  size: 18, color: Color(0xFF374151)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bar_chart_outlined,
              size: 64, color: Color(0xFFD1D5DB)),
          SizedBox(height: 16),
          Text('Chưa có giao dịch nào',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B7280))),
        ],
      ),
    );
  }

  // ── Main Content ─────────────────────────────────────────────
  Widget _buildContent() {
    final summary = _data!['summary'] as Map<String, dynamic>;
    final daily = (_data!['daily'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    final totalBuy  = (summary['total_buy']  as num).toDouble();
    final totalSell = (summary['total_sell'] as num).toDouble();
    final netPnl    = (summary['net_pnl']    as num).toDouble();
    final totalTx   = (summary['total_transactions'] as num).toInt();
    final isPnlPos  = netPnl >= 0;

    return RefreshIndicator(
      onRefresh: _fetchStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),

            // ── Period Selector ─────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildPeriodSelector(),
            ),

            const SizedBox(height: 16),

            // ── Summary Cards ───────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      label: 'Tổng mua',
                      value: '\$${_fmt(totalBuy)}',
                      icon: Icons.arrow_downward_rounded,
                      color: const Color(0xFF2563EB),
                      bg: const Color(0xFFEFF6FF),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _summaryCard(
                      label: 'Tổng bán',
                      value: '\$${_fmt(totalSell)}',
                      icon: Icons.arrow_upward_rounded,
                      color: const Color(0xFF10B981),
                      bg: const Color(0xFFF0FDF4),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _summaryCard(
                      label: 'Lãi/Lỗ ròng',
                      value:
                          '${isPnlPos ? '+' : ''}\$${_fmt(netPnl.abs())}',
                      icon: isPnlPos
                          ? Icons.trending_up
                          : Icons.trending_down,
                      color: isPnlPos
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                      bg: isPnlPos
                          ? const Color(0xFFF0FDF4)
                          : const Color(0xFFFFF5F5),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _summaryCard(
                      label: 'Số giao dịch',
                      value: '$totalTx',
                      icon: Icons.swap_horiz_rounded,
                      color: const Color(0xFF7C3AED),
                      bg: const Color(0xFFF5F3FF),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Chart Mode Toggle ───────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Text(
                    'Biểu đồ cột',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F2937)),
                  ),
                  const Spacer(),
                  _modeToggle('Theo số tiền', 'amount'),
                  const SizedBox(width: 8),
                  _modeToggle('Theo số lượng', 'count'),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Bar Chart ────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFF3F4F6)),
                ),
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
                child: _buildBarChart(daily),
              ),
            ),

            const SizedBox(height: 16),

            // ── Legend ───────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _legendDot(const Color(0xFF2563EB), 'Mua'),
                  const SizedBox(width: 20),
                  _legendDot(const Color(0xFF10B981), 'Bán'),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Daily Detail Table ───────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildDailyTable(daily),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ── Period Selector ──────────────────────────────────────────
  Widget _buildPeriodSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF3F4F6))),
      child: Row(
        children: _dayOptions.map((opt) {
          final selected = _selectedDays == opt['value'] as int;
          return Expanded(
            child: InkWell(
              onTap: () {
                setState(() => _selectedDays = opt['value'] as int);
                _fetchStats();
              },
              borderRadius: BorderRadius.circular(8),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF2563EB)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  opt['label'] as String,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: selected ? Colors.white : const Color(0xFF9CA3AF),
                  ),
                ),
              ),  
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Mode Toggle ──────────────────────────────────────────────
  Widget _modeToggle(String label, String mode) {
    final selected = _chartMode == mode;
    return InkWell(
      onTap: () => setState(() => _chartMode = mode),
      borderRadius: BorderRadius.circular(6),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF2563EB) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF6B7280),
          ),
        ),
      ),
    );
  }

  // ── Bar Chart ────────────────────────────────────────────────
  Widget _buildBarChart(List<Map<String, dynamic>> daily) {
    final useAmount = _chartMode == 'amount';

    // Tính max value để scale bar
    double maxVal = 1.0;
    for (final d in daily) {
      final b = useAmount
          ? (d['buy_total']  as num).toDouble()
          : (d['buy_count']  as num).toDouble();
      final s = useAmount
          ? (d['sell_total'] as num).toDouble()
          : (d['sell_count'] as num).toDouble();
      maxVal = max(maxVal, max(b, s));
    }

    // Lấy subset hiển thị: tối đa 14 cột để không quá chật
    final displayed = daily.length > 14
        ? daily.sublist(daily.length - 14)
        : daily;

    const barH = 180.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Y-axis label
        Text(
          useAmount ? 'Số tiền (USD)' : 'Số lượng giao dịch',
          style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF9CA3AF),
              fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: barH + 36,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: displayed.map((d) {
              final buyVal = useAmount
                  ? (d['buy_total']  as num).toDouble()
                  : (d['buy_count']  as num).toDouble();
              final sellVal = useAmount
                  ? (d['sell_total'] as num).toDouble()
                  : (d['sell_count'] as num).toDouble();

              final buyH  = maxVal > 0 ? (buyVal  / maxVal) * barH : 0.0;
              final sellH = maxVal > 0 ? (sellVal / maxVal) * barH : 0.0;

              final hasTx = buyVal > 0 || sellVal > 0;

              // Label ngày: DD/MM
              final parts = (d['date'] as String).split('-');
              final label = '${parts[2]}/${parts[1]}';

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      // Pair of bars: Buy (Blue) | Sell (Green)
                      SizedBox(
                        height: barH,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // BUY bar
                            Tooltip(
                              message: useAmount
                                  ? 'Mua: \$${_fmt(buyVal)}'
                                  : 'Mua: ${buyVal.toInt()} giao dịch',
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeOutCubic,
                                width: 6,
                                height: buyH.clamp(0, barH),
                                decoration: BoxDecoration(
                                  color: hasTx
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFFE5E7EB),
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(3)),
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            // SELL bar
                            Tooltip(
                              message: useAmount
                                  ? 'Bán: \$${_fmt(sellVal)}'
                                  : 'Bán: ${sellVal.toInt()} giao dịch',
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeOutCubic,
                                width: 6,
                                height: sellH.clamp(0, barH),
                                decoration: BoxDecoration(
                                  color: hasTx
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFE5E7EB),
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(3)),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      // X label
                      Text(
                        label,
                        style: const TextStyle(
                            fontSize: 8,
                            color: Color(0xFF9CA3AF),
                            fontWeight: FontWeight.w500),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (displayed.length < daily.length)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Đang hiển thị ${displayed.length} ngày gần nhất trên ${daily.length} ngày',
              style: const TextStyle(
                  fontSize: 10, color: Color(0xFF9CA3AF)),
            ),
          ),
      ],
    );
  }

  // ── Daily Table ──────────────────────────────────────────────
  Widget _buildDailyTable(List<Map<String, dynamic>> daily) {
    // Chỉ hiển thị các ngày có giao dịch, mới nhất lên đầu
    final active = daily
        .where((d) =>
            (d['buy_count'] as num).toInt() > 0 ||
            (d['sell_count'] as num).toInt() > 0)
        .toList()
        .reversed
        .toList();

    if (active.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Center(
          child: Text(
            'Không có giao dịch trong kỳ này',
            style: TextStyle(color: Color(0xFF9CA3AF)),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        children: [
          // Table header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFF9FAFB),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: const Row(
              children: [
                Expanded(
                    flex: 3,
                    child: Text('Ngày',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF6B7280)))),
                Expanded(
                    flex: 3,
                    child: Text('Mua',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2563EB)))),
                Expanded(
                    flex: 3,
                    child: Text('Bán',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF10B981)))),
                Expanded(
                    flex: 3,
                    child: Text('Ròng',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF374151)))),
              ],
            ),
          ),
          ...active.asMap().entries.map((entry) {
            final i = entry.key;
            final d = entry.value;
            final buyTotal  = (d['buy_total']  as num).toDouble();
            final sellTotal = (d['sell_total'] as num).toDouble();
            final buyCount  = (d['buy_count']  as num).toInt();
            final sellCount = (d['sell_count'] as num).toInt();
            final net       = sellTotal - buyTotal;
            final isPos     = net >= 0;

            // Format date: YYYY-MM-DD → DD/MM/YYYY
            final parts = (d['date'] as String).split('-');
            final dateLabel = '${parts[2]}/${parts[1]}/${parts[0]}';

            return Column(
              children: [
                if (i > 0)
                  const Divider(
                      color: Color(0xFFF3F4F6), height: 1, indent: 16),
                Container(
                  color: i.isEven ? Colors.white : const Color(0xFFFAFAFA),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      // Date
                      Expanded(
                          flex: 3,
                          child: Text(dateLabel,
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF374151)))),
                      // Buy
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            Text(
                              buyCount > 0 ? '\$${_fmt(buyTotal)}' : '—',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: buyCount > 0
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFFD1D5DB)),
                            ),
                            if (buyCount > 0)
                              Text(
                                '$buyCount giao dịch',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF9CA3AF)),
                              ),
                          ],
                        ),
                      ),
                      // Sell
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            Text(
                              sellCount > 0 ? '\$${_fmt(sellTotal)}' : '—',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: sellCount > 0
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFD1D5DB)),
                            ),
                            if (sellCount > 0)
                              Text(
                                '$sellCount giao dịch',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF9CA3AF)),
                              ),
                          ],
                        ),
                      ),
                      // Net
                      Expanded(
                        flex: 3,
                        child: Text(
                          net == 0
                              ? '—'
                              : '${isPos ? '+' : ''}\$${_fmt(net.abs())}',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: net == 0
                                  ? const Color(0xFFD1D5DB)
                                  : isPos
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFEF4444)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  // ── Summary Card ─────────────────────────────────────────────
  Widget _summaryCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    required Color bg,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF9CA3AF),
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(value,
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      children: [
        Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B7280))),
      ],
    );
  }

  /// Format number: >= 1000 → '1.2k', >= 1M → '1.2M'
  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(2)}M';
    if (v >= 1000)    return '${(v / 1000).toStringAsFixed(1)}k';
    return v.toStringAsFixed(2);
  }
}
