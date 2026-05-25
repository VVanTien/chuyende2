import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'dart:math';

class CreateLoanScreen extends StatefulWidget {
  const CreateLoanScreen({super.key});

  @override
  State<CreateLoanScreen> createState() => _CreateLoanScreenState();
}

class _CreateLoanScreenState extends State<CreateLoanScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _amtCtrl   = TextEditingController();
  final _noteCtrl  = TextEditingController();

  int    _term    = 12; // months
  String _purpose = 'personal';
  bool   _isSubmitting = false;

  final Map<String, double> _rates = {
    'home':      5.5,
    'car':       7.0,
    'education': 4.5,
    'business':  9.0,
    'personal':  11.0,
    'other':     12.0,
  };

  final List<Map<String, dynamic>> _purposeOptions = [
    {'label': 'Cá nhân',  'value': 'personal',  'icon': Icons.person},
    {'label': 'Nhà ở',      'value': 'home',      'icon': Icons.home},
    {'label': 'Xe cộ',       'value': 'car',       'icon': Icons.directions_car},
    {'label': 'Giáo dục', 'value': 'education', 'icon': Icons.school},
    {'label': 'Kinh doanh',  'value': 'business',  'icon': Icons.business_center},
    {'label': 'Khác',     'value': 'other',     'icon': Icons.more_horiz},
  ];

  final List<int> _termOptions = [3, 6, 12, 24, 36, 60];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _amtCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amtCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      final res = await ApiClient().get('/loans/rates');
      final ratesData = res.data['data'] as Map<String, dynamic>;
      setState(() {
        for (final e in ratesData.entries) {
          _rates[e.key] = (e.value as num).toDouble();
        }
      });
    } catch (_) {}
  }

  double get _principal {
    return double.tryParse(_amtCtrl.text.replaceAll(',', '')) ?? 0;
  }

  double get _rate => _rates[_purpose] ?? 10.0;

  Map<String, double> get _preview {
    if (_principal <= 0) return {'monthly': 0, 'total': 0};
    
    final r = _rate / 12 / 100;
    double monthly;

    if (r == 0) {
      monthly = _principal / _term;
    } else {
      final factor = pow(1 + r, _term);
      monthly = _principal * (r * factor) / (factor - 1);
    }

    final total = monthly * _term;
    
    return {
      'monthly': monthly,
      'total':   total,
    };
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      await ApiClient().post('/loans', data: {
        'purpose':       _purpose,
        'purpose_note':  _noteCtrl.text.trim(),
        'principal':     _principal,
        'term_months':   _term,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Đã phê duyệt khoản vay và giải ngân vào ví của bạn!'),
            backgroundColor: Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context);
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
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(50),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Đăng ký vay vốn',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                        Text('Nhận tiền ngay lập tức',
                            style: TextStyle(
                                fontSize: 12, color: Colors.white70)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionLabel('Mục đích vay'),
                      const SizedBox(height: 8),
                      _buildPurposeSelector(),

                      const SizedBox(height: 20),

                      _sectionLabel('Số tiền vay (\$)'),
                      const SizedBox(height: 8),
                      _inputField(
                        controller: _amtCtrl,
                        hint: '0.00',
                        prefixIcon: Icons.attach_money,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                        validator: (v) {
                          final val = double.tryParse(v ?? '');
                          if (val == null || val < 100) {
                            return 'Số tiền tối thiểu là \$100';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _sectionLabel('Thời hạn trả góp'),
                          Text('$_term tháng', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2563EB))),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Slider(
                          value: _termOptions.indexOf(_term).toDouble(),
                          min: 0,
                          max: (_termOptions.length - 1).toDouble(),
                          divisions: _termOptions.length - 1,
                          activeColor: const Color(0xFF2563EB),
                          inactiveColor: const Color(0xFFE2E8F0),
                          label: '$_term tháng',
                          onChanged: (val) {
                            setState(() => _term = _termOptions[val.toInt()]);
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('3 tháng', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                          const Text('60 tháng', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12)),
                        ],
                      ),

                      const SizedBox(height: 20),

                      _sectionLabel('Ghi chú thêm (Tùy chọn)'),
                      const SizedBox(height: 8),
                      _inputField(
                        controller: _noteCtrl,
                        hint: 'Bạn sẽ dùng khoản vay này làm gì?',
                        prefixIcon: Icons.notes,
                      ),

                      const SizedBox(height: 24),

                      _buildPreviewCard(preview),

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: const Color(0xFFC7D2FE),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Đăng ký ngay', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        ),
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPurposeSelector() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _purposeOptions.map((opt) {
        final val = opt['value'] as String;
        final selected = _purpose == val;
        final rate = _rates[val] ?? 10.0;
        
        return InkWell(
          onTap: () => setState(() => _purpose = val),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFFEEF2FF) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? const Color(0xFF2563EB) : const Color(0xFFE2E8F0),
                width: selected ? 2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(opt['icon'] as IconData, size: 16, color: selected ? const Color(0xFF2563EB) : const Color(0xFF64748B)),
                const SizedBox(width: 6),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(opt['label'] as String,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: selected ? const Color(0xFF1E3A8A) : const Color(0xFF334155))),
                    Text('$rate%/năm',
                        style: TextStyle(
                            fontSize: 10,
                            color: selected ? const Color(0xFF2563EB) : const Color(0xFF94A3B8))),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPreviewCard(Map<String, double> preview) {
    final monthly = preview['monthly']!;
    final total   = preview['total']!;
    final hasAmt  = _principal > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1B4B),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calculate_outlined, color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              const Text('Ước tính khoản vay',
                  style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _previewStat('Trả góp hàng tháng', hasAmt ? '\$${monthly.toStringAsFixed(2)}' : '—', const Color(0xFF818CF8)),
              const Icon(Icons.add, color: Colors.white30, size: 18),
              _previewStat('Tổng tiền phải trả', hasAmt ? '\$${total.toStringAsFixed(2)}' : '—', const Color(0xFFFCA5A5)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _previewStat(String label, String value, Color valueColor) => Column(
        children: [
          Text(value, style: TextStyle(color: valueColor, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        ],
      );

  Widget _sectionLabel(String text) => Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
      );

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData prefixIcon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(prefixIcon, color: const Color(0xFF94A3B8), size: 20),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFF4F46E5), width: 1.5),
          ),
        ),
      );
}
