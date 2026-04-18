import 'package:flutter/material.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';

class PortfolioScreen extends StatelessWidget {
  const PortfolioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Title ─────────────────────────────────────
              Container(
                color: Colors.white,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: const Center(
                  child: Text(
                    'My Portfolio',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // ── Balance & Profit ──────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          'Total Balance',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9CA3AF),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          r'$24,500.00',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF111827),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: const [
                        Text(
                          'Total Profit',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9CA3AF),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          r'+$1,240.50',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Holdings List ─────────────────────────────
              const CustomCard(
                isHaveBottom: true,
                initials: 'AP',
                title: 'AAPL',
                subtitle: '10 Shares',
                price: r'$1,502.50',
                profit: r'+$50.00',
                isPositive: true,
                avgCost: r'$145.25',
                current: r'$150.25',
              ),
              const CustomCard(
                isHaveBottom: true,
                initials: 'TS',
                title: 'TSLA',
                subtitle: '5 Shares',
                price: r'$1,050.00',
                profit: r'-$25.00',
                isPositive: false,
                avgCost: r'$215.00',
                current: r'$210.00',
              ),
              const CustomCard(
                isHaveBottom: true,
                initials: 'AM',
                title: 'AMZN',
                subtitle: '20 Shares',
                price: r'$2,600.00',
                profit: r'+$120.00',
                isPositive: true,
                avgCost: r'$124.00',
                current: r'$130.00',
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}