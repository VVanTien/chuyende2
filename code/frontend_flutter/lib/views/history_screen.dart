import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/views/investment_history_screen.dart';

enum TransactionStatus { completed, pending, failed }

enum TransactionFilter { all, deposits, withdrawals, investments }

class HistoryTransaction {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String amount;
  final bool isPositive;
  final TransactionStatus status;
  final String group;

  const HistoryTransaction({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isPositive,
    required this.status,
    required this.group,
  });
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  TransactionFilter _selected = TransactionFilter.all;

  Future<List<HistoryTransaction>> _fetchTransactions() async {
    final res = await ApiClient().get('/transactions');
    final List<dynamic> data = res.data['data'] ?? [];
    
    return data.map((item) {
      final type = (item['type'] as String?)?.toUpperCase() ?? '';
      final statusStr = (item['status'] as String?)?.toUpperCase() ?? 'PENDING';
      final amount = (item['total_amount'] as num?)?.toDouble() ?? 0.0;
      final assetSymbol = item['asset_symbol'] ?? '';
      final createdAt = DateTime.parse(item['createdAt']).toLocal();
      
      IconData icon;
      Color iconColor;
      Color iconBg;
      String title;
      String subtitle;
      bool isPositive;
      
      if (type == 'DEPOSIT') {
        icon = Icons.download_rounded;
        iconColor = const Color(0xFF10B981);
        iconBg = const Color(0xFFD1FAE5);
        title = 'Nạp tiền';
        subtitle = 'Ví tiền • ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}';
        isPositive = true;
      } else if (type == 'WITHDRAW') {
        icon = Icons.upload_rounded;
        iconColor = const Color(0xFFEF4444);
        iconBg = const Color(0xFFFEE2E2);
        title = 'Rút tiền';
        subtitle = 'Ví tiền • ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}';
        isPositive = false;
      } else if (type == 'BUY') {
        icon = Icons.shopping_cart_outlined;
        iconColor = const Color(0xFF2563EB);
        iconBg = const Color(0xFFEFF6FF);
        title = 'Mua $assetSymbol';
        subtitle = 'Đầu tư • ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}';
        isPositive = false; // Tiền ra khỏi ví
      } else {
        icon = Icons.trending_up;
        iconColor = const Color(0xFF10B981);
        iconBg = const Color(0xFFD1FAE5);
        title = 'Bán $assetSymbol';
        subtitle = 'Đầu tư • ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}';
        isPositive = true; // Tiền vào ví
      }
      
      TransactionStatus status;
      if (statusStr == 'COMPLETED') status = TransactionStatus.completed;
      else if (statusStr == 'FAILED') status = TransactionStatus.failed;
      else status = TransactionStatus.pending;
      
      final String group = "${createdAt.day}/${createdAt.month}/${createdAt.year}";

      return HistoryTransaction(
        icon: icon,
        iconColor: iconColor,
        iconBg: iconBg,
        title: title,
        subtitle: subtitle,
        amount: '${isPositive ? '+' : '-'}\$${amount.toStringAsFixed(2)}',
        isPositive: isPositive,
        status: status,
        group: group,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            // ── App Bar ──────────────────────────────────────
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
                        'Lịch sử giao dịch',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ),
                  ),
                  // ── Stats button ─────────────────────
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const InvestmentHistoryScreen(),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: const Icon(Icons.bar_chart_rounded,
                          color: Color(0xFF2563EB), size: 18),
                    ),
                  ),
                ],
              ),
            ),

            // ── Filter Tabs ──────────────────────────────────
            Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.only(left: 16, right: 16, bottom: 12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children:
                      TransactionFilter.values.map((filter) {
                    final label = _filterLabel(filter);
                    final isSelected = _selected == filter;
                    return GestureDetector(
                      onTap: () => setState(() => _selected = filter),
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF2563EB)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF9CA3AF),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            const Divider(height: 1, color: Color(0xFFF3F4F6)),

            // ── Transaction List ─────────────────────────────
            Expanded(
              child: FutureBuilder<List<HistoryTransaction>>(
                future: _fetchTransactions(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Lỗi: ${snapshot.error}'));
                  }
                  
                  final transactions = snapshot.data ?? [];
                  if (transactions.isEmpty) {
                    return const Center(child: Text("Không có giao dịch nào."));
                  }
                  
                  // Filter
                  final filtered = transactions.where((t) {
                    if (_selected == TransactionFilter.all) return true;
                   if (_selected == TransactionFilter.deposits && t.title.contains('Nạp tiền')) return true;
                    if (_selected == TransactionFilter.withdrawals && t.title.contains('Rút tiền')) return true;
                    if (_selected == TransactionFilter.investments && (t.title.contains('Mua') || t.title.contains('Bán'))) return true;
                    return false;
                  }).toList();

                  final groups = filtered.map((t) => t.group).toSet().toList();

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: groups.length,
                    itemBuilder: (context, groupIndex) {
                      final group = groups[groupIndex];
                      final items = filtered.where((t) => t.group == group).toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                            child: Text(
                              group,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF9CA3AF),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          ...items.map((t) => _buildItem(t)),
                        ],
                      );
                    },
                  );
                }
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _filterLabel(TransactionFilter f) {
    switch (f) {
      case TransactionFilter.all:
        return 'Tất cả';
      case TransactionFilter.deposits:
        return 'Nạp tiền';
      case TransactionFilter.withdrawals:
        return 'Rút tiền';
      case TransactionFilter.investments:
        return 'Đầu tư';
    }
  }

  Widget _buildItem(HistoryTransaction t) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF3F4F6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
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
              color: t.iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(t.icon, color: t.iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  t.subtitle,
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
                t.amount,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: t.isPositive
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                ),
              ),
              const SizedBox(height: 4),
              _buildStatusBadge(t.status),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(TransactionStatus status) {
    Color bg;
    Color text;
    String label;
    switch (status) {
      case TransactionStatus.completed:
        bg = const Color(0xFFD1FAE5);
        text = const Color(0xFF059669);
        label = 'HOÀN THÀNH';
        break;
      case TransactionStatus.pending:
        bg = const Color(0xFFFEF3C7);
        text = const Color(0xFFD97706);
        label = 'CHỜ XỬ LÝ';
        break;
      case TransactionStatus.failed:
        bg = const Color(0xFFFEE2E2);
        text = const Color(0xFFDC2626);
        label = 'THẤT BẠI';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: text,
        ),
      ),
    );
  }
}
