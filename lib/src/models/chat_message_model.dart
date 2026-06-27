import 'package:freezed_annotation/freezed_annotation.dart';

import '../enum/chat_message_type.dart';

part 'chat_message_model.freezed.dart';

@freezed
abstract class ChatMessageModel with _$ChatMessageModel {
  factory ChatMessageModel({
    required String text,
    required DateTime timestamp,
    required bool isUser,
    required ChatMessageType? messageType,
    int? id,
    Map<String, dynamic>? actions,
    bool? isSave
  }) = _ChatMessageModel;

  const ChatMessageModel._();

  /// ✅ Manual fromJson
  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? castActions(dynamic actions) {
      if (actions == null) return null;
      if (actions is Map<String, dynamic>) return actions;
      if (actions is Map) {
        return Map<String, dynamic>.from(actions);
      }
      return null;
    }
    return ChatMessageModel(
      text: json['text'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      isUser: json['isUser'] as bool,
      messageType: ChatMessageType.values[json['messageType'] as int? ?? 0],
      id: json['id'] as int?,
      actions: castActions(json['actions']),
      isSave: json['isSave'] ?? false
    );
  }

  /// ✅ Manual toJson
  Map<String, dynamic> toJson() {
    return {
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'isUser': isUser,
      'messageType': messageType?.index ?? 0,
      'id': id,
      'actions': actions,
      'isSave': isSave ?? false,
    };
  }
}
