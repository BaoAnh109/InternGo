import 'dart:async';

import 'package:socket_io_client/socket_io_client.dart' as socket_io;

import '../../core/config/build_environment.dart';
import 'chat_models.dart';

class ChatSocketService {
  final StreamController<ChatMessageModel> _messages =
      StreamController<ChatMessageModel>.broadcast();
  final StreamController<String> _errors = StreamController<String>.broadcast();
  final StreamController<void> _connected = StreamController<void>.broadcast();
  socket_io.Socket? _socket;

  Stream<ChatMessageModel> get messages => _messages.stream;
  Stream<String> get errors => _errors.stream;
  Stream<void> get connected => _connected.stream;

  void connect({required String token, required String conversationId}) {
    disconnect();
    final baseUrl = BuildEnvironment.apiBaseUrl.trim();
    if (baseUrl.isEmpty) return;
    final baseUri = Uri.tryParse(baseUrl);
    if (baseUri == null || !baseUri.hasAuthority) {
      _errors.add('SERVICE_NOT_CONFIGURED');
      return;
    }
    final apiPath = baseUri.path.replaceFirst(RegExp(r'/api/?$'), '');
    final origin = baseUri.replace(path: apiPath, query: null, fragment: null);
    final options =
        socket_io.OptionBuilder()
            .setTransports(['websocket'])
            .setAuth({'token': token})
            .disableAutoConnect()
            .build()
          ..addAll({'forceNew': true, 'multiplex': false});
    final socket = socket_io.io(origin.toString(), options);
    _socket = socket;
    socket.onConnect((_) {
      _connected.add(null);
      socket.emitWithAck(
        'chat:authorize',
        {'conversationId': conversationId},
        ack: (dynamic response) {
          if (response is Map && response['success'] != true) {
            final error = response['error'];
            _errors.add(
              error is Map && error['code'] is String
                  ? error['code'] as String
                  : 'RESOURCE_NOT_FOUND',
            );
          }
        },
      );
    });
    socket.onConnectError((dynamic error) {
      _errors.add(error is Error ? error.toString() : '$error');
    });
    socket.on('chat:message', (dynamic payload) {
      if (payload is Map) {
        try {
          _messages.add(
            ChatMessageModel.fromJson(Map<String, dynamic>.from(payload)),
          );
        } catch (_) {
          _errors.add('INTERNAL_ERROR');
        }
      }
    });
    socket.connect();
  }

  void disconnect() {
    final socket = _socket;
    _socket = null;
    socket?.dispose();
  }

  Future<void> dispose() async {
    disconnect();
    await _messages.close();
    await _errors.close();
    await _connected.close();
  }
}
