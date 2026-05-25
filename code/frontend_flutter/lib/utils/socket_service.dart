import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';

/// Model đơn giản cho một tick giá từ server
class PriceTick {
  final String symbol;
  final double currentPrice;
  final double changePercent;

  PriceTick({
    required this.symbol,
    required this.currentPrice,
    required this.changePercent,
  });

  factory PriceTick.fromMap(Map<String, dynamic> map) => PriceTick(
        symbol: map['symbol'] as String,
        currentPrice: (map['current_price'] as num).toDouble(),
        changePercent: (map['change_percent'] as num).toDouble(),
      );
}

/// Singleton service quản lý kết nối Socket.io
class SocketService {
  static final SocketService _instance = SocketService._internal();
  factory SocketService() => _instance;
  SocketService._internal();

  IO.Socket? _socket;

  // Map symbol → danh sách listeners
  final Map<String, List<void Function(PriceTick)>> _listeners = {};

  // Global listener nhận toàn bộ batch update
  final List<void Function(List<PriceTick>)> _globalListeners = [];

  // Raw per-tick listeners (không gắn với symbol cụ thể)
  final List<void Function(PriceTick)> _rawTickListeners = [];

  bool get isConnected => _socket?.connected ?? false;

  // ─── Kết nối ────────────────────────────────────────────────
  Future<void> connect(String baseUrl) async {
    if (_socket != null && _socket!.connected) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';

    // Socket URL = baseUrl không có /api
    final socketUrl = baseUrl.replaceAll('/api', '');

    _socket = IO.io(
      socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .setAuth({'token': token})
          .build(),
    );

    _socket!.onConnect((_) {
      print('[Socket] Connected to $socketUrl');
    });

    _socket!.onDisconnect((_) {
      print('[Socket] Disconnected');
    });

    _socket!.onConnectError((err) {
      print('[Socket] Connection error: $err');
    });

    // Lắng nghe batch update toàn bộ giá (mỗi 15 giây)
    _socket!.on('price_update', (data) {
      if (data is! List) return;
      final ticks = data
          .whereType<Map<String, dynamic>>()
          .map(PriceTick.fromMap)
          .toList();

      // Notify global listeners
      for (final cb in _globalListeners) {
        cb(ticks);
      }

      // Notify per-symbol listeners
      for (final tick in ticks) {
        final callbacks = _listeners[tick.symbol];
        if (callbacks != null) {
          for (final cb in callbacks) {
            cb(tick);
          }
        }
      }
    });

    // Lắng nghe tick riêng theo symbol (sau khi subscribe)
    _socket!.on('price_tick', (data) {
      if (data is! Map<String, dynamic>) return;
      final tick = PriceTick.fromMap(data);

      // Notify per-symbol listeners
      final callbacks = _listeners[tick.symbol];
      if (callbacks != null) {
        for (final cb in callbacks) {
          cb(tick);
        }
      }

      // Notify raw tick listeners
      for (final cb in _rawTickListeners) {
        cb(tick);
      }
    });

    _socket!.connect();
  }

  // ─── Đăng ký nhận cập nhật toàn bộ giá ─────────────────────
  void onPriceUpdate(void Function(List<PriceTick>) callback) {
    _globalListeners.add(callback);
  }

  void removeGlobalListener(void Function(List<PriceTick>) callback) {
    _globalListeners.remove(callback);
  }

  // ─── Subscribe theo symbol cụ thể ─────────────────────────────────
  void subscribeSymbol(String symbol, void Function(PriceTick) callback) {
    final sym = symbol.toUpperCase();
    _listeners.putIfAbsent(sym, () => []).add(callback);
    _socket?.emit('subscribe', sym);
  }

  void unsubscribeSymbol(String symbol, void Function(PriceTick) callback) {
    final sym = symbol.toUpperCase();
    _listeners[sym]?.remove(callback);
    if (_listeners[sym]?.isEmpty ?? false) {
      _listeners.remove(sym);
      _socket?.emit('unsubscribe', sym);
    }
  }

  // ─── Short-form aliases (dùng trong AddTransactionScreen) ────────────
  /// Chỉ gửi lệnh emit 'subscribe' lên server, không attach listener
  void subscribe(String symbol) =>
      _socket?.emit('subscribe', symbol.toUpperCase());

  /// Gửi lệnh emit 'unsubscribe' lên server
  void unsubscribe(String symbol) =>
      _socket?.emit('unsubscribe', symbol.toUpperCase());

  /// Thêm raw listener – nhận mọi price_tick (bất kể symbol)
  void onPriceTick(void Function(PriceTick) callback) {
    _rawTickListeners.add(callback);
  }

  /// Xóa raw tick listener
  void removePriceTickListener(void Function(PriceTick) callback) {
    _rawTickListeners.remove(callback);
  }

  // ─── Ngắt kết nối ────────────────────────────────────────────────
  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _listeners.clear();
    _globalListeners.clear();
    _rawTickListeners.clear();
  }
}
