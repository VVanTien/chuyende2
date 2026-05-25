import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:frontend_flutter/utils/api_client.dart';

class CreateSavingsPlanScreen extends StatefulWidget {
  const CreateSavingsPlanScreen({super.key});

  @override
  State<CreateSavingsPlanScreen> createState() =>
      _CreateSavingsPlanScreenState();
}

class _CreateSavingsPlanScreenState extends State<CreateSavingsPlanScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _amtCtrl   = TextEditingController();

  int    _term         = 12;       // months
  String _interestType = 'simple'; // 'simple' | 'compound'
  bool   _isSubmitting = false;
  double _walletBalance = 0;

  // Bảng lãi suất mặc định (sẽ override nếu backend trả về)
  final Map<int, double> _rates = {
    1:  3.5,
    3:  4.5,
    6:  5.5,
    12: 6.5,
    24: 7.0,
    36: 7.5,
  };

  final List<Map<String, dynamic>> _termOptions = [
    {'label': '1 tháng',    'value': 1},
    {'label': '3 tháng',   'value': 3},
    {'label': '6 tháng',   'value': 6},
    {'label': '1 năm',     'value': 12},
    {'label': '2 năm',    'value': 24},
    {'label': '3 năm',    'value': 36},
  ];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _amtCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amtCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    try {
      final results = await Future.wait([
        ApiClient().get('/savings/rates'),
        ApiClient().get('/user/dashboard'),
      ]);
      final ratesData = results[0].data['data'] as Map<String, dynamic>;
      final balance = (results[1].data['data']['balance'] as num).toDouble();
      setState(() {
        _walletBalance = balance;
        for (final e in ratesData.entries) {
          _rates[int.parse(e.key)] = (e.value as num).toDouble();
        }
      });
    } catch (_) {}
  }

  // ── Calculated preview ────────────────────────────────────────
  double get _principal {
    return double.tryParse(_amtCtrl.text.replaceAll(',', '')) ?? 0;
  }

  double get _rate => _rates[_term] ?? 5.0;

  Map<String, double> get _preview {
    if (_principal <= 0) return {'interest': 0, 'payout': 0};
    final r = _rate / 100;
    final t = _term / 12;
    double payout;
    if (_interestType == 'compound') {
      payout = _principal * _pow(1 + r / 12, _term);
    } else {
      payout = _principal * (1 + r * t);
    }
    final interest = payout - _principal;
    return {
      'interest': double.parse(interest.toStringAsFixed(2)),
      'payout':   double.parse(payout.toStringAsFixed(2)),
    };
  }

  double _pow(double base, int exp) {
    double result = 1;
    for (int i = 0; i < exp; i++) {
      result *= base;
    }
    return result;
  }

  DateTime get _maturityDate {
    final now = DateTime.now();
    return DateTime(now.year, now.month + _term, now.day);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_principal > _walletBalance) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Số dư ví không đủ!'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      await ApiClient().post('/savings', data: {
        'name':          _nameCtrl.text.trim(),
        'principal':     _principal,
        'term_months':   _term,
        'interest_type': _interestType,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '🎉 Đã tạo kế hoạch "${_nameCtrl.text.trim()}"!'),
            backgroundColor: const Color(0xFF10B981),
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
    final matDate = _maturityDate;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0369A1), Color(0xFF0EA5E9)],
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
                      child: const Icon(Icons.arrow_back,
                          color: Colors.white, size: 18),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tạo kế hoạch tiết kiệm',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white)),
                        Text('Thiết lập mục tiêu tiết kiệm mới',
                            style: TextStyle(
                                fontSize: 12, color: Colors.white70)),
                      ],
                    ),
                  ),
                  // Wallet balance badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.account_balance_wallet_outlined,
                            color: Colors.white70, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          '\$${_walletBalance.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold),
                        ),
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
                      // ── Plan Name ─────────────────────────────
                      _sectionLabel('Tên kế hoạch'),
                      const SizedBox(height: 8),
                      _inputField(
                        controller: _nameCtrl,
                        hint: 'VD: Quỹ khẩn cấp, Du lịch...',
                        prefixIcon: Icons.label_outline,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Vui lòng nhập tên kế hoạch';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // ── Amount ────────────────────────────────
                      _sectionLabel('Số tiền gửi'),
                      const SizedBox(height: 8),
                      _inputField(
                        controller: _amtCtrl,
                        hint: '0.00',
                        prefixIcon: Icons.attach_money,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d*'))
                        ],
                        validator: (v) {
                          final val = double.tryParse(v ?? '');
                          if (val == null || val <= 0) {
                            return 'Nhập số tiền hợp lệ';
                          }
                          if (val > _walletBalance) {
                            return 'Vượt quá số dư ví (\$${_walletBalance.toStringAsFixed(2)})';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 20),

                      // ── Term Selector ─────────────────────────
                      _sectionLabel('Kỳ hạn gửi'),
                      const SizedBox(height: 8),
                      _buildTermSelector(),

                      const SizedBox(height: 20),

                      // ── Interest Type ─────────────────────────
                      _sectionLabel('Loại tiền lãi'),
                      const SizedBox(height: 8),
                      _buildInterestTypeSelector(),

                      const SizedBox(height: 24),

                      // ── Live Preview Card ─────────────────────
                      _buildPreviewCard(preview, matDate),

                      const SizedBox(height: 24),

                      // ── Submit Button ─────────────────────────
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0EA5E9),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                const Color(0xFFBAE6FD),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white),
                                )
                              : const Text(
                                  'Tạo kế hoạch tiết kiệm',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold),
                                ),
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

  // ── Term Selector ─────────────────────────────────────────────
  Widget _buildTermSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2.5,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
        children: _termOptions.map((opt) {
          final val = opt['value'] as int;
          final selected = _term == val;
          final rate = _rates[val] ?? 5.0;
          return InkWell(
            onTap: () => setState(() => _term = val),
            borderRadius: BorderRadius.circular(10),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFF0EA5E9)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF0EA5E9)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    opt['label'] as String,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : const Color(0xFF475569),
                    ),
                  ),
                  Text(
                    '$rate%/năm',
                    style: TextStyle(
                      fontSize: 9,
                      color: selected
                          ? Colors.white70
                          : const Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Interest Type Selector ────────────────────────────────────
  Widget _buildInterestTypeSelector() {
    return Row(
      children: [
        Expanded(child: _interestTypeCard('simple', 'Lãi đơn',
            'Lãi chỉ tính trên tiền gốc', Icons.linear_scale)),
        const SizedBox(width: 10),
        Expanded(child: _interestTypeCard('compound', 'Lãi kép',
            'Lãi tính trên gốc + lãi tích lũy', Icons.show_chart)),
      ],
    );
  }

  Widget _interestTypeCard(
      String type, String title, String desc, IconData icon) {
    final selected = _interestType == type;
    return InkWell(
      onTap: () => setState(() => _interestType = type),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFFE0F2FE)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? const Color(0xFF0EA5E9)
                : const Color(0xFFE2E8F0),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon,
                color: selected
                    ? const Color(0xFF0EA5E9)
                    : const Color(0xFF94A3B8),
                size: 22),
            const SizedBox(height: 8),
            Text(title,
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? const Color(0xFF0369A1)
                        : const Color(0xFF334155))),
            const SizedBox(height: 4),
            Text(desc,
                style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }

  // ── Live Preview Card ─────────────────────────────────────────
  Widget _buildPreviewCard(
      Map<String, double> preview, DateTime matDate) {
    final interest = preview['interest']!;
    final payout   = preview['payout']!;
    final hasAmt   = _principal > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E3A5F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.calculate_outlined,
                  color: Colors.white70, size: 16),
              const SizedBox(width: 6),
              const Text('Xem trước dự kiến',
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _previewStat(
                  'Tiền gửi',
                  hasAmt ? '\$${_principal.toStringAsFixed(2)}' : '—',
                  Colors.white70),
              const Icon(Icons.arrow_forward,
                  color: Colors.white30, size: 18),
              _previewStat(
                  'Lãi suất (${ _rate}%)',
                  hasAmt ? '+\$${interest.toStringAsFixed(2)}' : '—',
                  const Color(0xFF86EFAC)),
              const Icon(Icons.arrow_forward,
                  color: Colors.white30, size: 18),
              _previewStat(
                  'Bạn nhận được',
                  hasAmt ? '\$${payout.toStringAsFixed(2)}' : '—',
                  const Color(0xFF7DD3FC)),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      color: Colors.white54, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Đáo hạn vào ${matDate.day.toString().padLeft(2, '0')}/${matDate.month.toString().padLeft(2, '0')}/${matDate.year}',
                    style: const TextStyle(
                        color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0EA5E9).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  _interestType == 'compound'
                      ? 'Lãi kép'
                      : 'Lãi đơn',
                  style: const TextStyle(
                      color: Color(0xFF7DD3FC),
                      fontSize: 10,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _previewStat(String label, String value, Color valueColor) =>
      Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: valueColor,
                  fontSize: 16,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  color: Colors.white54, fontSize: 10)),
        ],
      );

  Widget _sectionLabel(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Color(0xFF334155),
        ),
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
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
            borderSide:
                const BorderSide(color: Color(0xFF0EA5E9), width: 1.5),
          ),
        ),
      );
}
