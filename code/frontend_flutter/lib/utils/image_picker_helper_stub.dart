import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

Future<({Uint8List? bytes, String? name})> pickImageBytes() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.image,
    withData: true,
  );
  if (result == null || result.files.isEmpty) {
    return (bytes: null, name: null);
  }
  return (bytes: result.files.first.bytes, name: result.files.first.name);
}
