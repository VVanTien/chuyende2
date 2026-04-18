import 'package:flutter/material.dart';
import 'package:frontend_flutter/views/add_transaction_screen.dart';
import 'package:frontend_flutter/views/notification_screen.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';
import 'package:frontend_flutter/views/widget/custom_chart.dart';

class HomeScreen extends StatelessWidget {
  final Function(int) navigateToPortfolio;

  const HomeScreen({super.key, required this.navigateToPortfolio});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ──────────────────────────────────────
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: const Color(0xFFE5E7EB),
                      child: const Icon(Icons.person, color: Colors.grey, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Good morning,',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9CA3AF),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Alex Morgan',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                      ),
                      child: IconButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const NotificationScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.notifications_outlined,
                            color: Color(0xFF374151), size: 22),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Portfolio Value Card ─────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Portfolio Value',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF9CA3AF),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        r'$24,500.00',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF111827),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: const [
                          Icon(Icons.call_made, color: Color(0xFF10B981), size: 16),
                          SizedBox(width: 4),
                          Text(
                            r'+$1,240.50 (5.2%)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const CustomChart(),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── Action Buttons ───────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const AddTransactionScreen()),
                        ),
                        icon: const Icon(Icons.add, size: 20),
                        label: const Text('Add'),
                        style: ElevatedButton.styleFrom(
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
                        onPressed: () => navigateToPortfolio(1),
                        icon: Icon(Icons.pie_chart_rounded,
                            color: Theme.of(context).primaryColor, size: 20),
                        label: Text(
                          'Portfolio',
                          style: TextStyle(
                            color: Theme.of(context).primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: const Color(0xFFEFF6FF),
                          side: BorderSide(color: const Color(0xFFBFDBFE)),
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

              // ── Top Assets Header ────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Top Assets',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    GestureDetector(
                      onTap: () {},
                      child: Text(
                        'See All',
                        style: TextStyle(
                          color: Theme.of(context).primaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ── Assets List ──────────────────────────────────
              const CustomCard(
                isHaveBottom: false,
                initials: 'AP',
                title: 'AAPL',
                subtitle: 'Apple Inc.',
                price: r'$150.25',
                profit: '+1.2%',
                isPositive: true,
              ),
              const CustomCard(
                isHaveBottom: false,
                initials: 'MS',
                title: 'MSFT',
                subtitle: 'Microsoft',
                price: r'$280.40',
                profit: '+0.8%',
                isPositive: true,
              ),
              const CustomCard(
                isHaveBottom: false,
                initials: 'NV',
                title: 'NVDA',
                subtitle: 'NVIDIA Corp',
                price: r'$450.20',
                profit: '+2.4%',
                isPositive: true,
              ),
              const CustomCard(
                isHaveBottom: false,
                initials: 'GO',
                title: 'GOOGL',
                subtitle: 'Alphabet Inc.',
                price: r'$135.80',
                profit: '+0.5%',
                isPositive: true,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
