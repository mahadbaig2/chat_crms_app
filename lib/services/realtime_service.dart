import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../core/constants/api_constants.dart';
import '../core/constants/realtime_events.dart';

class RealtimeService {
  io.Socket? _socket;
  
  final _eventController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get events => _eventController.stream;

  final _connectionController = StreamController<bool>.broadcast();
  Stream<bool> get connectionStatus => _connectionController.stream;

  RealtimeService();

  void connect(String token) {
    if (_socket?.connected ?? false) {
      // Check if token is different
      final currentAuth = _socket!.io.options?['auth'] as Map<String, dynamic>?;
      if (currentAuth?['token'] == token) return;

      _socket?.disconnect();
      _socket?.dispose();
    }

    _socket = io.io(
      ApiConstants.wsUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling']) // Allow polling for web stability
          .setPath(ApiConstants.wsPath) // Use the correct path /ws
          .setAuth({'token': token})
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    _socket!.onConnect((_) {
      print('Realtime: Connected');
      _connectionController.add(true);
      _setupHandlers();
    });

    _socket!.onDisconnect((_) {
      print('Realtime: Disconnected');
      _connectionController.add(false);
    });

    _socket!.onError((err) {
      print('Realtime Error: $err');
      _eventController.add({'event': RealtimeEvents.error, 'data': err});
    });
  }

  void _setupHandlers() {
    final eventsToListen = [
      RealtimeEvents.connected,
      RealtimeEvents.messageNew,
      RealtimeEvents.messageEdited,
      RealtimeEvents.messageDeleted,
      RealtimeEvents.messageReactionChanged,
      RealtimeEvents.conversationCreated,
      RealtimeEvents.conversationUpdated,
      RealtimeEvents.conversationMemberAdded,
      RealtimeEvents.conversationMemberRemoved,
      RealtimeEvents.conversationRead,
      RealtimeEvents.conversationDelivered,
      RealtimeEvents.typingStart,
      RealtimeEvents.typingStop,
      RealtimeEvents.recordingStart,
      RealtimeEvents.recordingStop,
      RealtimeEvents.presenceUpdate,
    ];

    for (final event in eventsToListen) {
      _socket!.on(event, (data) {
        _eventController.add({'event': event, 'data': data});
      });
    }
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }

  void joinConversation(String conversationId) {
    _socket?.emit(RealtimeEvents.conversationJoin, {'conversation_id': conversationId});
  }

  void leaveConversation(String conversationId) {
    _socket?.emit(RealtimeEvents.conversationLeave, {'conversation_id': conversationId});
  }

  void emitTyping(String conversationId, bool isTyping) {
    _socket?.emit(
      isTyping ? RealtimeEvents.clientTypingStart : RealtimeEvents.clientTypingStop,
      {'conversation_id': conversationId},
    );
  }

  void emitRecording(String conversationId, bool isRecording) {
    _socket?.emit(
      isRecording ? RealtimeEvents.clientRecordingStart : RealtimeEvents.clientRecordingStop,
      {'conversation_id': conversationId},
    );
  }

  void dispose() {
    disconnect();
    _eventController.close();
    _connectionController.close();
  }
}
