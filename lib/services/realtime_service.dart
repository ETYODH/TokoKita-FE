import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/api_config.dart';

/// Event realtime dari backend (Socket.IO).
class RealtimeEvent {
  final String name;
  final Map<String, dynamic> payload;

  const RealtimeEvent({required this.name, required this.payload});

  Map<String, dynamic>? get order {
    final value = payload['order'];
    if (value is Map) return Map<String, dynamic>.from(value);
    return null;
  }
}

/// Koneksi Socket.IO tunggal untuk seluruh aplikasi.
///
/// Polling REST tetap dipakai sebagai fallback, jadi bila Socket.IO tidak bisa
/// terhubung (mis. serverless/Vercel) UI tetap mendapat data terbaru.
class RealtimeService {
  RealtimeService._();

  static final RealtimeService instance = RealtimeService._();

  final StreamController<RealtimeEvent> _controller =
      StreamController<RealtimeEvent>.broadcast();

  io.Socket? _socket;
  String? _token;
  bool _connecting = false;

  Stream<RealtimeEvent> get events => _controller.stream;

  bool get connected => _socket?.connected == true;

  Future<void> connect() async {
    if (_connecting) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token') ?? '';
    if (token.isEmpty) return;

    if (_socket != null && _token == token) {
      if (!(_socket?.connected ?? false)) _socket?.connect();
      return;
    }

    _connecting = true;
    _disposeSocket();
    _token = token;

    try {
      final socket = io.io(
        ApiConfig.baseUrl,
        io.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .disableAutoConnect()
            .enableReconnection()
            .setAuth({'token': token})
            .build(),
      );

      socket.onConnect((_) {
        // ignore: avoid_print
        print('[realtime] connected');
      });
      socket.onConnectError((error) {
        // ignore: avoid_print
        print('[realtime] connect error: $error');
      });
      socket.onError((error) {
        // ignore: avoid_print
        print('[realtime] error: $error');
      });

      for (final eventName in const ['order:new', 'order:updated', 'payment:cash-requested']) {
        socket.on(eventName, (data) {
          if (data is Map) {
            _controller.add(
              RealtimeEvent(
                name: eventName,
                payload: Map<String, dynamic>.from(data),
              ),
            );
          }
        });
      }

      _socket = socket;
      socket.connect();
    } finally {
      _connecting = false;
    }
  }

  void disconnect() {
    _disposeSocket();
    _token = null;
  }

  void _disposeSocket() {
    final socket = _socket;
    _socket = null;
    if (socket == null) return;
    socket.off('order:new');
    socket.off('order:updated');
    socket.off('payment:cash-requested');
    socket.disconnect();
    socket.dispose();
  }
}
