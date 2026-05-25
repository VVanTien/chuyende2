// Tự động chọn đúng implementation theo platform:
// - Web  → image_picker_helper_web.dart (dùng dart:html trực tiếp)
// - Mobile/Desktop → image_picker_helper_stub.dart (dùng file_picker package)
export 'image_picker_helper_stub.dart'
    if (dart.library.html) 'image_picker_helper_web.dart';
