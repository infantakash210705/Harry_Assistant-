// lib/core/network/websocket_client.dart
import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/status.dart' as ws_status;
import '../constants/api_constants.dart';
import '../storage/secure_storage.dart';
import '../errors/exceptions.dart';

/// Connection lifecycle states exposed to listeners.
enum SocketStatus { disconnected, connecting, connected, reconnecting, failed }

/// Lightweight WebSocket client with auto-reconnect (exponential backoff)
/// and JSON message framing. Used for low-latency push channels that sit
/// alongside the SSE-based chat stream — e.g. live task updates,
/// presence/typing indicators across a user's devices.
///
/// Note: Harry's primary chat responses stream over Server-Sent Events
/// (see ChatBloc), not this client. This is for secondary realtime needs.
class WebSocketClient {
  final SecureStorageService _secureStorage;

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  Timer? _reconnectTimer;
  Timer? _heartbeatTimer;

  int _reconnectAttempts = 0;
  static const _maxReconnectAttempts = 8;
  static const _heartbeatInterval = Duration(seconds: 30);

  final _statusController = StreamController<SocketStatus>.broadcast();
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();

  SocketStatus _status = SocketStatus.disconnected;

  WebSocketClient(this._secureStorage);

  /// Emits connection status transitions.
  Stream<SocketStatus> get statusStream => _statusController.stream;

  /// Emits decoded JSON messages received from the server.
  Stream<Map<String, dynamic>> get messages => _messageController.stream;

  SocketStatus get status => _status;
  bool get isConnected => _status == SocketStatus.connected;

  /// Opens the connection. Safe to call multiple times — no-ops if
  /// already connected or connecting.
  Future<void> connect() async {
    if (_status == SocketStatus.connected || _status == SocketStatus.connecting) {
      return;
    }

    _setStatus(SocketStatus.connecting);

    try {
      final token = await _secureStorage.getToken();
      if (token == null) {
        _setStatus(SocketStatus.failed);
        throw const UnauthenticatedException();
      }

      final wsUrl = ApiConstants.baseUrl
          .replaceFirst('http://', 'ws://')
          .replaceFirst('https://', 'wss://');

      _channel = WebSocketChannel.connect(
        Uri.parse('$wsUrl/ws?token=$token'),
      );

      _subscription = _channel!.stream.listen(
        _onMessage,
        onError: _onError,
        onDone: _onDone,
        cancelOnError: true,
      );

      _setStatus(SocketStatus.connected);
      _reconnectAttempts = 0;
      _startHeartbeat();
    } catch (e) {
      _setStatus(SocketStatus.failed);
      _scheduleReconnect();
    }
  }

  /// Sends a JSON-encodable payload to the server.
  void send(Map<String, dynamic> payload) {
    if (!isConnected || _channel == null) return;
    try {
      _channel!.sink.add(jsonEncode(payload));
    } catch (_) {
      // Swallow — the onError/onDone handlers will trigger reconnect logic.
    }
  }

  /// Subscribes to a specific channel/topic (server-side routing convention:
  /// `{"type": "subscribe", "channel": "tasks"}`).
  void subscribe(String channel) => send({'type': 'subscribe', 'channel': channel});

  /// Unsubscribes from a channel.
  void unsubscribe(String channel) => send({'type': 'unsubscribe', 'channel': channel});

  void _onMessage(dynamic raw) {
    try {
      final decoded = jsonDecode(raw as String) as Map<String, dynamic>;
      if (decoded['type'] == 'pong') return; // heartbeat ack, don't forward
      _messageController.add(decoded);
    } catch (_) {
      // Ignore malformed frames rather than crashing the stream.
    }
  }

  void _onError(Object error) {
    _setStatus(SocketStatus.failed);
    _scheduleReconnect();
  }

  void _onDone() {
    if (_status != SocketStatus.disconnected) {
      _setStatus(SocketStatus.failed);
      _scheduleReconnect();
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(_heartbeatInterval, (_) {
      if (isConnected) send({'type': 'ping'});
    });
  }

  void _scheduleReconnect() {
    if (_reconnectAttempts >= _maxReconnectAttempts) {
      _setStatus(SocketStatus.failed);
      return;
    }
    _setStatus(SocketStatus.reconnecting);
    _reconnectAttempts++;

    // Exponential backoff: 1s, 2s, 4s, 8s... capped at 30s
    final delaySeconds = (1 << (_reconnectAttempts - 1)).clamp(1, 30);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), connect);
  }

  void _setStatus(SocketStatus newStatus) {
    _status = newStatus;
    _statusController.add(newStatus);
  }

  /// Closes the connection and cancels all timers/subscriptions.
  /// Call this on logout or app teardown.
  Future<void> disconnect() async {
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    await _subscription?.cancel();
    await _channel?.sink.close(ws_status.normalClosure);
    _channel = null;
    _setStatus(SocketStatus.disconnected);
    _reconnectAttempts = 0;
  }

  void dispose() {
    _reconnectTimer?.cancel();
    _heartbeatTimer?.cancel();
    _subscription?.cancel();
    _channel?.sink.close(ws_status.normalClosure);
    _statusController.close();
    _messageController.close();
  }
}