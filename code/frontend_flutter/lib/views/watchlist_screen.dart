import 'package:flutter/material.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ─────────────────────────────────────
              Container(
                color: Colors.white,
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 20, 8, 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Watchlist',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                      ),
                      child: IconButton(
                        onPressed: () {},
                        icon: Icon(
                          Icons.add,
                          color: Theme.of(context).primaryColor,
                          size: 24,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // ── Watchlist Items ────────────────────────────
              const CustomCard(
                isHaveBottom: false,
                initials: 'NF',
                title: 'NFLX',
                subtitle: 'Netflix Inc.',
                price: r'$410.50',
                profit: '+1.5%',
                isPositive: true,
              ),
              const CustomCard(
                isHaveBottom: false,
                initials: 'DB',
                title: 'DBX',
                subtitle: 'Dropbox',
                price: r'$27.30',
                profit: '-0.4%',
                isPositive: false,
              ),
              const CustomCard(
                isHaveBottom: false,
                initials: 'SQ',
                title: 'SQ',
                subtitle: 'Block Inc.',
                price: r'$65.40',
                profit: '+3.2%',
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