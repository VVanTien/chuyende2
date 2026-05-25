// ignore: avoid_web_libraries_in_flutter
import 'dart:async';
// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;
import 'dart:typed_data';

Future<({Uint8List? bytes, String? name})> pickImageBytes() async {
  final completer = Completer<({Uint8List? bytes, String? name})>();

  final input = html.FileUploadInputElement()
    ..accept = 'image/*'
    ..style.display = 'none';

  // Phải gắn vào DOM để Chrome chấp nhận
  html.document.body!.append(input);
  input.click();

  input.onChange.listen((_) async {
    final files = input.files;
    if (files == null || files.isEmpty) {
      input.remove();
      completer.complete((bytes: null, name: null));
      return;
    }
    final file = files[0];
    final reader = html.FileReader();
    reader.readAsArrayBuffer(file);
    reader.onLoad.listen((_) {
      input.remove();
      final bytes = Uint8List.fromList(reader.result as List<int>);
      completer.complete((bytes: bytes, name: file.name));
    });
    reader.onError.listen((_) {
      input.remove();
      completer.complete((bytes: null, name: null));
    });
  });

  return completer.future;
}
