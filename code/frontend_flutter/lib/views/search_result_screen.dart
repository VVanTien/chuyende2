import 'package:flutter/material.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';

class SearchResultScreen extends StatelessWidget {
  final String query;

  const SearchResultScreen({super.key, this.query = 'Technology'});

  // Mock data for search results
  static const List<Map<String, dynamic>> _results = [
    {
      'initials': 'AP',
      'title': 'AAPL',
      'subtitle': 'Apple Inc.',
      'price': r'$178.45',
      'profit': '+1.42%',
      'isPositive': true,
    },
    {
      'initials': 'MS',
      'title': 'MSFT',
      'subtitle': 'Microsoft Corp.',
      'price': r'$342.10',
      'profit': '+0.85%',
      'isPositive': true,
    },
    {
      'initials': 'TS',
      'title': 'TSLA',
      'subtitle': 'Tesla, Inc.',
      'price': r'$238.50',
      'profit': '-2.14%',
      'isPositive': false,
    },
    {
      'initials': 'NV',
      'title': 'NVDA',
      'subtitle': 'NVIDIA Corporation',
      'price': r'$485.20',
      'profit': '+3.75%',
      'isPositive': true,
    },
    {
      'initials': 'GO',
      'title': 'GOOGL',
      'subtitle': 'Alphabet Inc.',
      'price': r'$142.30',
      'profit': '-0.42%',
      'isPositive': false,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Bar with Search Field ─────────────────
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  // Back button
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
                  const SizedBox(width: 12),
                  // Search bar (read-only, shows current query)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: const Color(0xFFF3F4F6)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.search,
                              color: Color(0xFF9CA3AF), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              query,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF374151),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const Icon(Icons.cancel_outlined,
                              color: Color(0xFF9CA3AF), size: 18),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Results Header ────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Market Results',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_results.length} FOUND',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // ── Results List ──────────────────────────────
            Expanded(
              child: ListView.builder(
                itemCount: _results.length,
                padding: EdgeInsets.zero,
                itemBuilder: (context, index) {
                  final item = _results[index];
                  return CustomCard(
                    isHaveBottom: false,
                    initials: item['initials'],
                    title: item['title'],
                    subtitle: item['subtitle'],
                    price: item['price'],
                    profit: item['profit'],
                    isPositive: item['isPositive'],
                  );
                },
              ),
            ),

            // ── Add New Asset Button ──────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.add_circle_outline, size: 20),
                  label: const Text('Add New Asset'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
