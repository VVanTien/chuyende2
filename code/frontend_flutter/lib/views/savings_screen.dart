import 'dart:math';
import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/views/create_savings_plan_screen.dart';

class SavingsScreen extends StatefulWidget {
  const SavingsScreen({super.key});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  bool _isLoading = true;
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _fetch();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final res = await ApiClient().get('/savings');
      if (mounted) {
        setState(() {
          _data = res.data['data'] as Map<String, dynamic>;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _data == null
                      ? _buildEmpty()
                      : _buildBody(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CreateSavingsPlanScreen(),
            ),
          );
          _fetch(); // Reload sau khi tạo
        },
        backgroundColor: const Color(0xFF0EA5E9),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Kế hoạch mới',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // ── Header + Hero card ────────────────────────────────────────
  Widget _buildHeader() {
    final ov = _data?['overview'] as Map<String, dynamic>?;
    final totalPrincipal = (ov?['total_principal'] as num?)?.toDouble() ?? 0;
    final totalInterest  = (ov?['total_interest']  as num?)?.toDouble() ?? 0;
    final totalPayout    = (ov?['total_payout']    as num?)?.toDouble() ?? 0;
    final activeCount    = (ov?['active_count']    as num?)?.toInt() ?? 0;
    final maturedCount   = (ov?['matured_count']   as num?)?.toInt() ?? 0;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0369A1), Color(0xFF0EA5E9)],
        ),
      ),
      child: Column(
        children: [
          // Title row
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.savings_outlined,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tiết kiệm',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Colors.white)),
                      Text('Tăng trưởng an toàn hơn',
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.white70)),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _fetch,
                  icon: const Icon(Icons.refresh, color: Colors.white70),
                ),
              ],
            ),
          ),

          // Hero overview card
          if (ov != null)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tổng tiền gửi',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('\$${_fmt(totalPrincipal)}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Tổng được nhận',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('\$${_fmt(totalPayout)}',
                              style: const TextStyle(
                                  color: Color(0xFF86EFAC),
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _miniStat('Lãi dự kiến',
                          '+\$${_fmt(totalInterest)}',
                          const Color(0xFF86EFAC)),
                      _miniStat(
                          'Đang đầu tư', '$activeCount', Colors.white),
                      _miniStat(
                          'Đáo hạn', '$maturedCount', const Color(0xFFFCD34D)),
                    ],
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: 16),

          // Tab bar
          TabBar(
            controller: _tabCtrl,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelStyle: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 14),
            tabs: const [
              Tab(text: 'Hiện tại'),
              Tab(text: 'Hoàn thành'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color valueColor) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: valueColor,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(color: Colors.white60, fontSize: 10)),
      ],
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.savings_outlined,
                size: 56, color: Color(0xFF0EA5E9)),
          ),
          const SizedBox(height: 20),
          const Text('Chưa có kế hoạch tiết kiệm nào',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B))),
          const SizedBox(height: 8),
          const Text('Nhấn nút phía dưới để tạo kế hoạch tiết kiệm đầu tiên của bạn',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B), fontSize: 14)),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final plans = (_data!['plans'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final defaultRates = (_data!['default_rates'] as Map<String, dynamic>?)
            ?.map((k, v) => MapEntry(k, (v as num).toDouble())) ??
        {};

    final active = plans.where((p) => p['status'] == 'ACTIVE').toList();
    final completed = plans
        .where((p) => p['status'] == 'MATURED' || p['status'] == 'WITHDRAWN')
        .toList();

    return RefreshIndicator(
      onRefresh: _fetch,
      child: TabBarView(
        controller: _tabCtrl,
        children: [
          // ─ Active tab
          active.isEmpty
              ? _emptyTab(
                  'Không có kế hoạch đang chạy',
                  'Bắt đầu tiết kiệm ngay — nhấn nút +!')
              : ListView.builder(
                  padding:
                      const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: active.length,
                  itemBuilder: (_, i) =>
                      _planCard(active[i], editable: true),
                ),

          // ─ Completed tab
          completed.isEmpty
              ? _emptyTab('Chưa có kế hoạch nào hoàn thành', '')
              : ListView.builder(
                  padding:
                      const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  itemCount: completed.length,
                  itemBuilder: (_, i) =>
                      _planCard(completed[i], editable: false),
                ),
        ],
      ),
    );
  }

  Widget _emptyTab(String title, String sub) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined,
              size: 48, color: Color(0xFFCBD5E1)),
          const SizedBox(height: 12),
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF94A3B8))),
          if (sub.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(sub,
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFFCBD5E1))),
          ],
        ],
      ),
    );
  }

  Widget _planCard(Map<String, dynamic> plan, {required bool editable}) {
    final name        = plan['name'] as String;
    final principal   = (plan['principal']     as num).toDouble();
    final interest    = (plan['total_interest'] as num).toDouble();
    final payout      = (plan['total_payout']   as num).toDouble();
    final rate        = (plan['interest_rate']  as num).toDouble();
    final termMonths  = (plan['term_months']    as num).toInt();
    final iType       = plan['interest_type'] as String;
    final status      = plan['status'] as String;
    final startDate   = DateTime.parse(plan['start_date'] as String).toLocal();
    final matDate     = DateTime.parse(plan['maturity_date'] as String).toLocal();
    final now         = DateTime.now();

    // Progress
    final totalMs    = matDate.difference(startDate).inMilliseconds;
    final elapsedMs  = now.difference(startDate).inMilliseconds;
    final progress   = (totalMs > 0
            ? (elapsedMs / totalMs).clamp(0.0, 1.0)
            : 1.0);
    final daysLeft   = matDate.difference(now).inDays;

    Color statusColor;
    String statusLabel;
    switch (status) {
      case 'MATURED':
        statusColor = const Color(0xFFF59E0B);
        statusLabel = 'Đáo hạn';
        break;
      case 'WITHDRAWN':
        statusColor = const Color(0xFF94A3B8);
        statusLabel = 'Đã rút';
        break;
      default:
        statusColor = const Color(0xFF10B981);
        statusLabel = daysLeft <= 0 ? 'Đến hạn hôm nay!' : 'Còn $daysLeft ngày';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Top section
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF0369A1), Color(0xFF0EA5E9)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'S',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E293B))),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              _chip(
                                  '$termMonths${termMonths == 1 ? ' tháng' : ' tháng'}',
                                  const Color(0xFFE0F2FE),
                                  const Color(0xFF0EA5E9)),
                              const SizedBox(width: 6),
                              _chip(
                                  iType == 'compound'
                                      ? 'Lãi kép'
                                      : 'Lãi đơn',
                                  const Color(0xFFF0FDF4),
                                  const Color(0xFF10B981)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(statusLabel,
                          style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Amount row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _amountCol('Tiền gốc', '\$${_fmt(principal)}',
                        const Color(0xFF334155)),
                    _amountCol('Lãi ($rate%)',
                        '+\$${_fmt(interest)}', const Color(0xFF10B981)),
                    _amountCol('Đáo hạn', '\$${_fmt(payout)}',
                        const Color(0xFF0EA5E9)),
                  ],
                ),

                const SizedBox(height: 16),

                // Progress bar
                if (status == 'ACTIVE') ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_fmtDate(startDate)}  →  ${_fmtDate(matDate)}',
                        style: const TextStyle(
                            fontSize: 11, color: Color(0xFF94A3B8)),
                      ),
                      Text('${(progress * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0EA5E9))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: const Color(0xFFE2E8F0),
                      valueColor: AlwaysStoppedAnimation<Color>(
                          progress >= 1.0
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFF0EA5E9)),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Action row (chỉ khi ACTIVE)
          if (editable) ...[
            const Divider(height: 1, color: Color(0xFFF1F5F9)),
            InkWell(
              onTap: () => _confirmWithdraw(plan),
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(18)),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    vertical: 12, horizontal: 18),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      daysLeft <= 0
                          ? Icons.check_circle_outline
                          : Icons.exit_to_app_outlined,
                      size: 16,
                      color: daysLeft <= 0
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      daysLeft <= 0 ? 'Thu tiền tiết kiệm' : 'Rút sớm',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: daysLeft <= 0
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmWithdraw(Map<String, dynamic> plan) async {
    final matDate   = DateTime.parse(plan['maturity_date'] as String).toLocal();
    final isEarly   = DateTime.now().isBefore(matDate);
    final payout    = (plan['total_payout'] as num).toDouble();
    final principal = (plan['principal']    as num).toDouble();
    final earlyEst  = principal + (payout - principal) * 0.5;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isEarly ? '⚠️ Rút sớm trước hạn' : '✅ Thu tiền tiết kiệm',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isEarly)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7ED),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: const Color(0xFFFED7AA)),
                ),
                child: Text(
                  'Rút sớm bị phạt 50% lãi. '
                  'Bạn sẽ nhận khoảng \$${earlyEst.toStringAsFixed(2)} '
                  'thay vì \$${payout.toStringAsFixed(2)}.',
                  style: const TextStyle(
                      fontSize: 13, color: Color(0xFF92400E)),
                ),
              )
            else
              Text(
                'Bạn sẽ nhận đủ số tiền \$${payout.toStringAsFixed(2)} gồm cả lãi.',
                style: const TextStyle(fontSize: 13, color: Color(0xFF374151)),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy',
                style: TextStyle(color: Color(0xFF6B7280))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isEarly
                  ? const Color(0xFFEF4444)
                  : const Color(0xFF10B981),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isEarly ? 'Vẫn rút' : 'Thu tiền'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final res =
          await ApiClient().post('/savings/${plan['_id']}/withdraw');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res.data['message'] as String),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );
        _fetch();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _chip(String label, Color bg, Color fg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(6)),
        child: Text(label,
            style: TextStyle(
                fontSize: 10, fontWeight: FontWeight.bold, color: fg)),
      );

  Widget _amountCol(String label, String value, Color valueColor) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: valueColor)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 10, color: Color(0xFF94A3B8))),
        ],
      );

  String _fmtDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(2)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}k';
    return v.toStringAsFixed(2);
  }
}
