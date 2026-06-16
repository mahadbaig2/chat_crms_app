class RealtimeEvents {
  RealtimeEvents._();

  // Server -> client
  static const String connected = 'connected';
  static const String error = 'error';
  static const String messageNew = 'message:new';
  static const String messageEdited = 'message:edited';
  static const String messageDeleted = 'message:deleted';
  static const String messageReactionChanged = 'message:reaction_changed';
  static const String conversationCreated = 'conversation:created';
  static const String conversationUpdated = 'conversation:updated';
  static const String conversationMemberAdded = 'conversation:member_added';
  static const String conversationMemberRemoved = 'conversation:member_removed';
  static const String conversationRead = 'conversation:read';
  static const String conversationDelivered = 'conversation:delivered';
  static const String typingStart = 'typing:start';
  static const String typingStop = 'typing:stop';
  static const String recordingStart = 'recording:start';
  static const String recordingStop = 'recording:stop';
  static const String presenceUpdate = 'presence:update';

  // Client -> server
  static const String conversationJoin = 'conversation:join';
  static const String conversationLeave = 'conversation:leave';
  static const String clientTypingStart = 'typing:start';
  static const String clientTypingStop = 'typing:stop';
  static const String clientRecordingStart = 'recording:start';
  static const String clientRecordingStop = 'recording:stop';
  static const String heartbeat = 'heartbeat';
}
