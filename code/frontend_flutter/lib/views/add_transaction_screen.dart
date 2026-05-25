import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/socket_service.dart';

class AddTransactionScreen extends StatefulWidget {
  final String? initialSymbol;
  final String? initialType; // 'BUY' hoặc 'SELL'

  const AddTransactionScreen({super.key, this.initialSymbol, this.initialType});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  late String _type; // 'BUY' hoặc 'SELL'
  late TextEditingController _symbolController;
  final TextEditingController _qtyController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  bool _isLoading = false;

  // Trạng thái giá real-time
  double? _livePrice;
  bool _isFetchingPrice = false;
  bool _priceIsLive = false;
  String _lastFetchedSymbol = '';

  // Debounce timer để không gọi API mỗi phím gõ
  Timer? _debounce;

  // Socket listener
  void Function(PriceTick)? _tickListener;

  // Ngày giao dịch, mặc định là hôm nay
  late DateTime _selectedDate;

  double get _totalAmount {
    final qty = double.tryParse(_qtyController.text) ?? 0;
    final price = double.tryParse(_priceController.text) ?? 0;
    return qty * price;
  }

  @override
  void initState() {
    super.initState();
    _type = widget.initialType ?? 'BUY';
    _symbolController = TextEditingController(text: widget.initialSymbol ?? '');
    _selectedDate = DateTime.now();

    // Nếu đã có symbol truyền vào → fetch giá ngay
    if (widget.initialSymbol != null && widget.initialSymbol!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _fetchAndSubscribePrice(widget.initialSymbol!.toUpperCase());
      });
    }

    // Lắng nghe thay đổi symbol để auto-fetch
    _symbolController.addListener(_onSymbolChanged);
  }

  void _onSymbolChanged() {
    _debounce?.cancel();
    final sym = _symbolController.text.trim().toUpperCase();
    if (sym.isEmpty) {
      _clearLivePrice();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 700), () {
      _fetchAndSubscribePrice(sym);
    });
  }

  Future<void> _fetchAndSubscribePrice(String symbol) async {
    if (symbol == _lastFetchedSymbol) return;
    if (symbol.length < 1) return;

    // Hủy subscription cũ
    _unsubscribeOldSymbol();

    setState(() {
      _isFetchingPrice = true;
      _priceIsLive = false;
    });

    try {
      final res = await ApiClient()
          .get('/market/assets/${symbol.toUpperCase()}');
      if (!mounted) return;

      final data = res.data['data'];
      final price = (data['current_price'] as num?)?.toDouble();

      if (price != null) {
        setState(() {
          _livePrice = price;
          _priceController.text = price.toStringAsFixed(2);
          _isFetchingPrice = false;
          _lastFetchedSymbol = symbol;
          _priceIsLive = SocketService().isConnected;
        });

        // Subscribe socket để nhận cập nhật giá real-time
        if (SocketService().isConnected) {
          SocketService().subscribe(symbol);
          _tickListener = (PriceTick tick) {
            if (!mounted) return;
            if (tick.symbol == symbol) {
              setState(() {
                _livePrice = tick.currentPrice;
                _priceController.text = tick.currentPrice.toStringAsFixed(2);
                _priceIsLive = true;
              });
            }
          };
          SocketService().onPriceTick(_tickListener!);
        }
      } else {
        setState(() => _isFetchingPrice = false);
      }
    } catch (_) {
      if (mounted) setState(() => _isFetchingPrice = false);
    }
  }

  void _unsubscribeOldSymbol() {
    if (_lastFetchedSymbol.isNotEmpty) {
      SocketService().unsubscribe(_lastFetchedSymbol);
    }
    if (_tickListener != null) {
      SocketService().removePriceTickListener(_tickListener!);
      _tickListener = null;
    }
    _lastFetchedSymbol = '';
  }

  void _clearLivePrice() {
    _unsubscribeOldSymbol();
    setState(() {
      _livePrice = null;
      _priceIsLive = false;
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _unsubscribeOldSymbol();
    _symbolController.removeListener(_onSymbolChanged);
    _symbolController.dispose();
    _qtyController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  // Gọi showDatePicker
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  String get _formattedDate {
    return '${_selectedDate.day.toString().padLeft(2, '0')}/'
        '${_selectedDate.month.toString().padLeft(2, '0')}/'
        '${_selectedDate.year}';
  }

  Future<void> _submit() async {
    final symbol = _symbolController.text.trim().toUpperCase();
    final qty = double.tryParse(_qtyController.text);
    final price = double.tryParse(_priceController.text);

    if (symbol.isEmpty || qty == null || qty <= 0 || price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng điền đầy đủ thông tin hợp lệ!'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final endpoint = _type == 'BUY' ? '/transactions/buy' : '/transactions/sell';
      await ApiClient().post(endpoint, data: {
        'symbol': symbol,
        'quantity': qty,
        'price': price,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _type == 'BUY'
                  ? 'Mua $symbol thành công!'
                  : 'Bán $symbol thành công!',
            ),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
        Navigator.pop(context);
      }
    } on DioException catch (e) {
      if (mounted) {
        String msg = 'Đã xảy ra lỗi giao dịch';
        if (e.response?.data != null && e.response!.data is Map && e.response!.data['message'] != null) {
          msg = e.response!.data['message'].toString();
        } else if (e.message != null) {
          msg = e.message!;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $msg'),
            backgroundColor: Colors.red,
          ),
        );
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
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBuy = _type == 'BUY';
    final accentColor = isBuy ? const Color(0xFF2563EB) : const Color(0xFFEF4444);
    final accentBg = isBuy ? const Color(0xFFEFF6FF) : const Color(0xFFFFF5F5);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────
              Row(
                children: [
                  Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFF6F8FA),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.close,
                          color: Colors.black87, size: 20),
                      onPressed: () {
                        if (Navigator.canPop(context)) Navigator.pop(context);
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    isBuy ? 'Lệnh Mua' : 'Lệnh Bán',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── BUY / SELL Toggle ─────────────────────────────
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: ['MUA', 'BÁN'].map((t) {
                    final selected = _type == (t == 'MUA' ? 'BUY' : 'SELL');
                    final color = t == 'MUA'
                        ? const Color(0xFF2563EB)
                        : const Color(0xFFEF4444);
                    return Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _type = t == 'MUA' ? 'BUY' : 'SELL'),
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: selected ? color : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            t,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: selected
                                  ? Colors.white
                                  : const Color(0xFF9CA3AF),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 24),
              Divider(color: Colors.grey[200], thickness: 1, height: 1),
              const SizedBox(height: 24),

              // ── Asset Symbol ──────────────────────────────────
              _label('Mã tài sản'),
              const SizedBox(height: 8),
              TextField(
                controller: _symbolController,
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15),
                onSubmitted: (val) {
                  final sym = val.trim().toUpperCase();
                  if (sym.isNotEmpty) _fetchAndSubscribePrice(sym);
                },
                decoration: _inputDecoration(
                  hint: 'VD: AAPL',
                  prefix: const Icon(Icons.search,
                      color: Color(0xFF9CA3AF), size: 22),
                  suffix: _isFetchingPrice
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                ),
              ),

              const SizedBox(height: 20),

              // ── Quantity & Price ──────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Số lượng'),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _qtyController,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          onChanged: (_) => setState(() {}),
                          decoration: _inputDecoration(hint: '0'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Label + LIVE badge
                        Row(
                          children: [
                            _label('Giá / Cổ phần (\$)'),
                            if (_priceIsLive) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 5,
                                      height: 5,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    const Text(
                                      'LIVE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: _priceIsLive
                                ? Border.all(
                                    color: const Color(0xFF10B981)
                                        .withOpacity(0.4),
                                    width: 1.5,
                                  )
                                : Border.all(color: Colors.transparent),
                          ),
                          child: TextField(
                            controller: _priceController,
                            readOnly: true,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            onChanged: (_) => setState(() {}),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: _priceIsLive
                                  ? const Color(0xFF059669)
                                  : const Color(0xFF1F2937),
                            ),
                            decoration: _inputDecoration(hint: '0.00'),
                          ),
                        ),
                        // Hint: giá tự động
                        if (_livePrice != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4, left: 4),
                            child: Text(
                              'Giá thị trường: \$${_livePrice!.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF6B7280),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // ── Date ──────────────────────────────────────────
              _label('Ngày giao dịch'),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          color: Color(0xFF9CA3AF), size: 20),
                      const SizedBox(width: 12),
                      Text(
                        _formattedDate,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF374151),
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.arrow_drop_down,
                          color: Color(0xFF9CA3AF)),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // ── Total Amount Card ─────────────────────────────
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 20, vertical: 20),
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: accentColor.withOpacity(0.2), width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tổng giá trị',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: accentColor.withOpacity(0.7),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isBuy
                              ? 'Tiền sẽ bị trừ khỏi ví'
                              : 'Tiền sẽ được cộng vào ví',
                          style: TextStyle(
                            fontSize: 11,
                            color: accentColor.withOpacity(0.5),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '\$${_totalAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                        color: accentColor,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ── Submit Button ─────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          isBuy ? 'Xác nhận Mua' : 'Xác nhận Bán',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: Color(0xFF4B5563),
          fontSize: 13,
        ),
      );

  InputDecoration _inputDecoration(
          {String hint = '', Widget? prefix, Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
        prefixIcon: prefix,
        suffixIcon: suffix != null
            ? Padding(
                padding: const EdgeInsets.all(14),
                child: suffix,
              )
            : null,
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      );
}
