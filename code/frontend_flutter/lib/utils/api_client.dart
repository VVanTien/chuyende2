import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  late Dio dio;

  static const String baseUrl = 'http://192.168.0.100:5000/api';
  // Web: http://localhost:5000/api
  // Mobile emulator: 'http://10.0.2.2:5000/api'
  // Điện thoại thật: 'http://192.168.x.x:5000/api'

  factory ApiClient() {
    return _instance;
  }

  ApiClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
        },
      ),
    );

    // Thêm Interceptor để tự động nhét Token vào mọi Request
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Lấy token từ bộ nhớ đệm
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('auth_token');

          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options); 
        },
        onResponse: (response, handler) {
          // Có thể log hoặc xử lý dữ liệu chung ở đây
          return handler.next(response);
        },
        onError: (DioException e, handler) async {
          // Ví dụ: Bị lỗi 401 (Hết hạn Token) -> tự động log out
          if (e.response?.statusCode == 401) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.remove('auth_token');
            // TODO: Bắn event để đẩy về màn hình Login
          }
          return handler.next(e);
        },
      ),
    );
  }

  // --- Các hàm gọi API tiện ích ---

  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) async {
    return await dio.get(path, queryParameters: queryParameters);
  }

  Future<Response> post(String path, {dynamic data}) async {
    return await dio.post(path, data: data);
  }

  Future<Response> put(String path, {dynamic data}) async {
    return await dio.put(path, data: data);
  }
  
  Future<Response> delete(String path) async {
    return await dio.delete(path);
  }
}
