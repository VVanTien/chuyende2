import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:frontend_flutter/utils/api_client.dart';
import 'package:frontend_flutter/utils/image_picker_helper.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  const EditProfileScreen({super.key, this.profile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _locationController;

  bool _isSaving = false;
  bool _isUploadingAvatar = false;
  String? _avatarUrl; // URL hiện tại từ server
  Uint8List? _previewBytes; // bytes preview tạm trước khi upload

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameController = TextEditingController(text: p?['name'] ?? '');
    _phoneController = TextEditingController(text: p?['phone'] ?? '');
    _locationController = TextEditingController(text: p?['location'] ?? '');
    _avatarUrl = p?['avatar'] as String?;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  // ── Chọn & upload ảnh ────────────────────────────────────────
  Future<void> _pickAndUploadAvatar() async {
    // pickImageBytes() tự chọn đúng implementation:
    //   - Web  → dart:html FileUploadInputElement (gắn vào DOM, không bị block)
    //   - Mobile/Desktop → file_picker package
    final (:bytes, :name) = await pickImageBytes();
    if (bytes == null || name == null) return;

    setState(() {
      _previewBytes = bytes;
      _isUploadingAvatar = true;
    });

    try {
      final formData = FormData.fromMap({
        'avatar': MultipartFile.fromBytes(bytes, filename: name),
      });

      final res = await ApiClient().dio.post('/user/avatar', data: formData);

      setState(() {
        _avatarUrl = res.data['data']['avatar'];
        _isUploadingAvatar = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ảnh đại diện đã được cập nhật!'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    } catch (e) {
      setState(() => _isUploadingAvatar = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi upload ảnh: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // ── Lưu thông tin profile ─────────────────────────────────────
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      await ApiClient().put('/user/profile', data: {
        'name': _nameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'location': _locationController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cập nhật thông tin thành công!'),
            backgroundColor: Color(0xFF10B981),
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String fullAvatarUrl = (_avatarUrl != null && _avatarUrl!.isNotEmpty)
        ? '${ApiClient.baseUrl.replaceAll('/api', '')}$_avatarUrl'
        : '';

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Column(
          children: [
            // ── App Bar ──────────────────────────────────────
            Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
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
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Chỉnh sửa hồ sơ',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1F2937),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 8),

                      // ── Avatar picker ──────────────────────
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 52,
                            backgroundColor: const Color(0xFFE5E7EB),
                            backgroundImage: _previewBytes != null
                                ? MemoryImage(_previewBytes!)
                                : (fullAvatarUrl.isNotEmpty
                                    ? NetworkImage(fullAvatarUrl)
                                        as ImageProvider
                                    : null),
                            child: (_previewBytes == null &&
                                    fullAvatarUrl.isEmpty)
                                ? const Icon(Icons.person,
                                    color: Color(0xFF9CA3AF), size: 56)
                                : null,
                          ),
                          if (_isUploadingAvatar)
                            Positioned.fill(
                              child: Container(
                                decoration: const BoxDecoration(
                                    color: Colors.black38,
                                    shape: BoxShape.circle),
                                child: const Center(
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                ),
                              ),
                            ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap:
                                  _isUploadingAvatar ? null : _pickAndUploadAvatar,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2563EB),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 2),
                                ),
                                child: const Icon(Icons.camera_alt,
                                    color: Colors.white, size: 16),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap:
                            _isUploadingAvatar ? null : _pickAndUploadAvatar,
                        child: const Text(
                          'Đổi ảnh đại diện',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      // ── Form fields ────────────────────────
                      _buildSection('THÔNG TIN CÁ NHÂN', [
                        _buildField(
                          label: 'Họ và tên',
                          controller: _nameController,
                          icon: Icons.person_outline,
                          hint: 'Nhập họ và tên đầy đủ',
                        ),
                        const SizedBox(height: 16),
                        _buildField(
                          label: 'Số điện thoại',
                          controller: _phoneController,
                          icon: Icons.phone_outlined,
                          hint: 'Nhập số điện thoại',
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 16),
                        _buildField(
                          label: 'Địa chỉ',
                          controller: _locationController,
                          icon: Icons.location_on_outlined,
                          hint: 'Nhập địa chỉ của bạn',
                        ),
                      ]),

                      const SizedBox(height: 32),

                      // ── Save Button ────────────────────────
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _save,
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2),
                                )
                              : const Text('Lưu thay đổi'),
                        ),
                      ),

                      const SizedBox(height: 12),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding:
                                const EdgeInsets.symmetric(vertical: 16),
                            side: const BorderSide(
                                color: Color(0xFFE5E7EB)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Hủy bỏ',
                            style: TextStyle(
                              color: Color(0xFF374151),
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),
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

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: Color(0xFF9CA3AF),
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3F4F6)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: Color(0xFF374151),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: (v) =>
              v == null || v.isEmpty ? 'Trường này là bắt buộc' : null,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon:
                Icon(icon, color: const Color(0xFF9CA3AF), size: 20),
          ),
        ),
      ],
    );
  }
}
