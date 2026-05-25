import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/socket_service.dart';
import 'package:frontend_flutter/views/asset_detail_screen.dart';
import 'package:frontend_flutter/views/search_result_screen.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _trending = [];
  bool _loadingTrending = true;
  String _selectedType = 'all'; // 'all' | 'stock' | 'etf' | 'crypto' | 'commodity'

  late void Function(List<PriceTick>) _priceListener;

  final List<Map<String, String>> _typeOptions = const [
    {'label': 'Tất cả',   'value': 'all'},
    {'label': 'Cổ phiếu', 'value': 'stock'},
    {'label': 'ETF',       'value': 'etf'},
    {'label': 'Crypto',    'value': 'crypto'},
    {'label': 'Hàng hóa',  'value': 'commodity'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchTrending();
    _priceListener = (List<PriceTick> ticks) {
      if (!mounted || _trending.isEmpty) return;
      setState(() {
        for (final tick in ticks) {
          final idx = _trending.indexWhere((a) => a['symbol'] == tick.symbol);
          if (idx != -1) {
            _trending[idx] = {
              ..._trending[idx],
              'current_price': tick.currentPrice,
              'change_percent': tick.changePercent,
            };
          }
        }
      });
    };
    SocketService().onPriceUpdate(_priceListener);
  }

  Future<void> _fetchTrending([String type = '']) async {
    setState(() => _loadingTrending = true);
    try {
      // Gọi đúng endpoint trending — sort theo volume DESC
      final params = <String, dynamic>{'limit': '8'};
      if (type.isNotEmpty) params['type'] = type;

      final res = await ApiClient().get('/market/trending', queryParameters: params);
      setState(() {
        _trending = List<Map<String, dynamic>>.from(
          (res.data['data'] as List).map((e) => Map<String, dynamic>.from(e)),
        );
        _loadingTrending = false;
      });
    } catch (_) {
      setState(() => _loadingTrending = false);
    }
  }

  void _onSearch() {
    final query = _searchController.text.trim();
    if (query.isEmpty && _selectedType == 'all') return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchResultScreen(
          query: query,
          initialType: _selectedType == 'all' ? '' : _selectedType,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    SocketService().removeGlobalListener(_priceListener);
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
                      'Tìm kiếm',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1F2937),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // ── Search Bar ────────────────────────────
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
                          hintText: 'Tìm cổ phiếu, ETF, crypto...',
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

                    const SizedBox(height: 12),

                    // ── Type Filter Chips ─────────────────────
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _typeOptions.map((opt) {
                          final selected = _selectedType == opt['value'];
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: InkWell(
                              onTap: () {
                                final newType = opt['value']!;
                                setState(() => _selectedType = newType);
                                // Luôn fetch lại trending với type mới
                                _fetchTrending(
                                  newType == 'all' ? '' : newType,
                                );
                                // Nếu đang có query → search lại luôn
                                if (_searchController.text.trim().isNotEmpty) {
                                  _onSearch();
                                }
                              },
                              borderRadius: BorderRadius.circular(20),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 7),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFF2563EB)
                                      : const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  opt['label']!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFF6B7280),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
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
                    Row(
                      children: [
                        const Text(
                          'Xu hướng',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '🔥 By Volume',
                            style: TextStyle(
                                fontSize: 10,
                                color: Color(0xFFD97706),
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              const SearchResultScreen(query: ''),
                        ),
                      ),
                      child: const Text(
                        'Xem tất cả',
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

              // ── Trending List (live) ──────────────────────────
              if (_loadingTrending)
                const Padding(
                  padding: EdgeInsets.all(24.0),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_trending.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20.0),
                  child: Center(child: Text('Chưa có dữ liệu cổ phiếu.')),
                )
              else
                Column(
                  children: _trending.map((asset) {
                    final symbol = asset['symbol'] as String? ?? '';
                    final name = asset['name'] as String? ?? '';
                    final price =
                        (asset['current_price'] as num?)?.toDouble() ?? 0.0;
                    final changePct =
                        (asset['change_percent'] as num?)?.toDouble() ?? 0.0;
                    final isPositive = changePct >= 0;
                    final sign = isPositive ? '+' : '';

                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AssetDetailScreen(symbol: symbol),
                        ),
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        child: CustomCard(
                          key: ValueKey(
                              '$symbol-${price.toStringAsFixed(2)}'),
                          isHaveBottom: false,
                          initials: symbol.length >= 2
                              ? symbol.substring(0, 2)
                              : symbol,
                          title: symbol,
                          subtitle: name,
                          price: '\$${price.toStringAsFixed(2)}',
                          profit: '$sign${changePct.toStringAsFixed(2)}%',
                          isPositive: isPositive,
                        ),
                      ),
                    );
                  }).toList(),
                ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}