import 'package:flutter/material.dart';
import 'package:frontend_flutter/views/search_result_screen.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();

  void _onSearch() {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchResultScreen(query: query),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Title + Search Bar ─────────────────────────
              Container(
                color: Colors.white,
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Search',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // ── Search Bar (tappable + submittable) ──
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFF3F4F6)),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onSubmitted: (_) => _onSearch(),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search stocks, ETFs...',
                          prefixIcon: const Icon(Icons.search,
                              color: Color(0xFF9CA3AF), size: 20),
                          suffixIcon: GestureDetector(
                            onTap: _onSearch,
                            child: Container(
                              margin: const EdgeInsets.all(8),
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2563EB),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.arrow_forward,
                                  color: Colors.white, size: 16),
                            ),
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // ── Trending Header ────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Trending',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const SearchResultScreen(query: 'Trending'),
                        ),
                      ),
                      child: const Text(
                        'See All',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2563EB),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // ── Trending List ─────────────────────────────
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
              const CustomCard(
                isHaveBottom: false,
                initials: 'ME',
                title: 'META',
                subtitle: 'Meta Platforms',
                price: r'$298.50',
                profit: '-1.1%',
                isPositive: false,
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}