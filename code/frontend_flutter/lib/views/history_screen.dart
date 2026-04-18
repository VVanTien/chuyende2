import 'package:flutter/material.dart';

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

  static const List<HistoryTransaction> _transactions = [
    HistoryTransaction(
      icon: Icons.download_rounded,
      iconColor: Color(0xFF10B981),
      iconBg: Color(0xFFD1FAE5),
      title: 'Deposit',
      subtitle: 'Bank Transfer • 10:45 AM',
      amount: r'+$2,500.00',
      isPositive: true,
      status: TransactionStatus.completed,
      group: 'TODAY',
    ),
    HistoryTransaction(
      icon: Icons.shopping_cart_outlined,
      iconColor: Color(0xFF2563EB),
      iconBg: Color(0xFFEFF6FF),
      title: 'Buy AAPL',
      subtitle: 'Investment • 09:12 AM',
      amount: r'-$450.25',
      isPositive: false,
      status: TransactionStatus.completed,
      group: 'TODAY',
    ),
    HistoryTransaction(
      icon: Icons.upload_rounded,
      iconColor: Color(0xFFEF4444),
      iconBg: Color(0xFFFEE2E2),
      title: 'Withdrawal',
      subtitle: 'To Bank • 04:30 PM',
      amount: r'-$1,200.00',
      isPositive: false,
      status: TransactionStatus.completed,
      group: 'YESTERDAY',
    ),
    HistoryTransaction(
      icon: Icons.trending_up,
      iconColor: Color(0xFF10B981),
      iconBg: Color(0xFFD1FAE5),
      title: 'Sell TSLA',
      subtitle: 'Investment • 11:20 AM',
      amount: r'+$890.50',
      isPositive: true,
      status: TransactionStatus.pending,
      group: 'YESTERDAY',
    ),
    HistoryTransaction(
      icon: Icons.cancel_outlined,
      iconColor: Color(0xFFEF4444),
      iconBg: Color(0xFFFEE2E2),
      title: 'Buy BTC',
      subtitle: 'Crypto • May 14',
      amount: r'-$500.00',
      isPositive: false,
      status: TransactionStatus.failed,
      group: 'MAY 12 - MAY 15',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final groups = _transactions.map((t) => t.group).toSet().toList();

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
                        'Transaction History',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.tune,
                        color: Color(0xFF374151), size: 22),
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
              child: ListView.builder(
                padding:
                    const EdgeInsets.symmetric(vertical: 8),
                itemCount: groups.length,
                itemBuilder: (context, groupIndex) {
                  final group = groups[groupIndex];
                  final items = _transactions
                      .where((t) => t.group == group)
                      .toList();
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
        return 'All';
      case TransactionFilter.deposits:
        return 'Deposits';
      case TransactionFilter.withdrawals:
        return 'Withdrawals';
      case TransactionFilter.investments:
        return 'Investments';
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
        label = 'COMPLETED';
        break;
      case TransactionStatus.pending:
        bg = const Color(0xFFFEF3C7);
        text = const Color(0xFFD97706);
        label = 'PENDING';
        break;
      case TransactionStatus.failed:
        bg = const Color(0xFFFEE2E2);
        text = const Color(0xFFDC2626);
        label = 'FAILED';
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
