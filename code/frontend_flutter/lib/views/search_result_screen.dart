import 'package:flutter/material.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/views/asset_detail_screen.dart';
import 'package:frontend_flutter/views/widget/custom_card.dart';

class SearchResultScreen extends StatefulWidget {
  final String query;
  final String initialType; // 'stock' | 'etf' | 'crypto' | 'commodity' | ''

  const SearchResultScreen({
    super.key,
    this.query = '',
    this.initialType = '',
  });

  @override
  State<SearchResultScreen> createState() => _SearchResultScreenState();
}

class _SearchResultScreenState extends State<SearchResultScreen> {
  late TextEditingController _controller;
  late String _currentQuery;
  late String _selectedType;
  List<dynamic> _results = [];
  bool _isLoading = false;
  String? _error;

  static const List<Map<String, String>> _typeOptions = [
    {'label': 'Tất cả',   'value': ''},
    {'label': 'Cổ phiếu', 'value': 'stock'},
    {'label': 'ETF',       'value': 'etf'},
    {'label': 'Crypto',    'value': 'crypto'},
    {'label': 'Hàng hóa', 'value': 'commodity'},
  ];

  // Màu sắc & icon theo loại asset
  static const Map<String, Map<String, dynamic>> _typeStyle = {
    'stock':     {'color': Color(0xFF2563EB), 'bg': Color(0xFFEFF6FF), 'icon': Icons.show_chart},
    'etf':       {'color': Color(0xFF7C3AED), 'bg': Color(0xFFF5F3FF), 'icon': Icons.pie_chart_outline},
    'crypto':    {'color': Color(0xFFF59E0B), 'bg': Color(0xFFFFFBEB), 'icon': Icons.currency_bitcoin},
    'commodity': {'color': Color(0xFF10B981), 'bg': Color(0xFFF0FDF4), 'icon': Icons.grain},
  };

  @override
  void initState() {
    super.initState();
    _currentQuery = widget.query;
    _selectedType = widget.initialType;
    _controller   = TextEditingController(text: _currentQuery);
    _fetchResults(_currentQuery, _selectedType);
  }

  Future<void> _fetchResults(String query, String type) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final params = <String, dynamic>{'isActive': 'true', 'limit': '50'};
      if (query.isNotEmpty) params['search'] = query.toUpperCase();
      if (type.isNotEmpty)  params['type']   = type;

      final res = await ApiClient().get('/market/assets', queryParameters: params);
      setState(() {
        _results  = res.data['data'] as List<dynamic>? ?? [];
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error    = e.toString();
        _isLoading = false;
      });
    }
  }

  void _onSearch() {
    final query = _controller.text.trim();
    setState(() => _currentQuery = query);
    _fetchResults(query, _selectedType);
  }

  void _onTypeChanged(String type) {
    setState(() => _selectedType = type);
    _fetchResults(_currentQuery, type);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Bar ──────────────────────────────────────
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Back button
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: const Color(0xFFF3F4F6)),
                          ),
                          child: const Icon(Icons.arrow_back,
                              color: Color(0xFF374151), size: 18),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Search bar
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF9FAFB),
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: const Color(0xFFF3F4F6)),
                          ),
                          child: TextField(
                            controller: _controller,
                            onSubmitted: (_) => _onSearch(),
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: 'Tìm cổ phiếu, ETF, crypto...',
                              prefixIcon: const Icon(Icons.search,
                                  color: Color(0xFF9CA3AF), size: 18),
                              suffixIcon: _controller.text.isNotEmpty
                                  ? GestureDetector(
                                      onTap: () {
                                        _controller.clear();
                                        setState(
                                            () => _currentQuery = '');
                                        _fetchResults('', _selectedType);
                                      },
                                      child: const Icon(
                                          Icons.cancel_outlined,
                                          color: Color(0xFF9CA3AF),
                                          size: 18),
                                    )
                                  : null,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // ── Filter Tabs ───────────────────────────
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _typeOptions.map((opt) {
                        final selected = _selectedType == opt['value'];
                        final typeStyle = opt['value']!.isNotEmpty
                            ? _typeStyle[opt['value']]
                            : null;
                        final activeColor = typeStyle != null
                            ? typeStyle['color'] as Color
                            : const Color(0xFF2563EB);
                        final activeBg = typeStyle != null
                            ? typeStyle['bg'] as Color
                            : const Color(0xFFEFF6FF);

                        return Padding(
                          padding: const EdgeInsets.only(right: 8, bottom: 12),
                          child: InkWell(
                            onTap: () => _onTypeChanged(opt['value']!),
                            borderRadius: BorderRadius.circular(20),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: selected
                                    ? activeColor
                                    : const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (typeStyle != null && selected)
                                    Padding(
                                      padding:
                                          const EdgeInsets.only(right: 4),
                                      child: Icon(
                                        typeStyle['icon'] as IconData,
                                        size: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  Text(
                                    opt['label']!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? Colors.white
                                          : const Color(0xFF6B7280),
                                    ),
                                  ),
                                ],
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

            // ── Results Header ─────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _currentQuery.isEmpty
                        ? (_selectedType.isEmpty
                            ? 'Tất cả tài sản'
                            : '${_selectedType[0].toUpperCase()}${_selectedType.substring(1)}')
                        : 'Kết quả cho "$_currentQuery"',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  if (!_isLoading)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_results.length} KẾT QUẢ',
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

            // ── Results List ───────────────────────────────
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text('Lỗi: $_error'))
                      : _results.isEmpty
                          ? _buildEmpty()
                          : ListView.builder(
                              itemCount: _results.length,
                              padding: EdgeInsets.zero,
                              itemBuilder: (context, index) {
                                final asset = _results[index];
                                final symbol =
                                    asset['symbol'] as String? ?? '';
                                final name =
                                    asset['name'] as String? ?? '';
                                final price =
                                    (asset['current_price'] as num?)
                                            ?.toDouble() ??
                                        0.0;
                                final changePct =
                                    (asset['change_percent'] as num?)
                                            ?.toDouble() ??
                                        0.0;
                                final isPositive = changePct >= 0;
                                final sign = isPositive ? '+' : '';

                                return GestureDetector(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          AssetDetailScreen(
                                              symbol: symbol),
                                    ),
                                  ),
                                  child: CustomCard(
                                    isHaveBottom: false,
                                    initials: symbol.length >= 2
                                        ? symbol.substring(0, 2)
                                        : symbol,
                                    title: symbol,
                                    subtitle: name,
                                    price:
                                        '\$${price.toStringAsFixed(2)}',
                                    profit:
                                        '$sign${changePct.toStringAsFixed(2)}%',
                                    isPositive: isPositive,
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off_rounded,
              size: 56, color: Color(0xFFD1D5DB)),
          const SizedBox(height: 16),
          Text(
            _currentQuery.isEmpty
                ? 'Không tìm thấy tài sản'
                : 'Không có kết quả cho "$_currentQuery"',
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF6B7280)),
          ),
          if (_selectedType.isNotEmpty) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => _onTypeChanged(''),
              child: const Text(
                'Xóa bộ lọc →',
                style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF2563EB),
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
