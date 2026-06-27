import 'dart:async';
import 'dart:developer';

import 'package:flutter/cupertino.dart';
import 'package:hive/hive.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/enum/chat_message_type.dart';
import 'package:whiskers_flutter_app/src/models/chat_message_model.dart';
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import 'package:whiskers_flutter_app/src/viewmodel/base_viewmodel.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';
import 'package:whiskers_flutter_app/src/viewmodel/video/gif_controller.dart';
import 'package:whiskers_flutter_app/src/widgets/video_screen/activity_screens/chat/chat_gif_controller.dart';

class ChatViewModel extends BaseViewModel<List<ChatMessageModel>> {
  ChatViewModel(this.ref) : super([]);

  final Ref ref;
  static const _boxName = "chat_messages";
  late Box _box;
  bool isTyping = false;
  bool isSyncing = false;
  bool isSendingMessage = false;

  @override
  Future<void> init({String docId = ''}) async {
    _box = await Hive.openBox(_boxName);

    final loaded = _box.values
        .map((e) => ChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    state = loaded;
  }

  @override
  void notifyChanges(List<ChatMessageModel> model) {
    state = model;
  }

  void setTyping(bool typing) {
    isTyping = typing;
    state = [...state];
  }

  void setSendingMessage(bool sending) {
    isSendingMessage = sending;
    state = [...state];
  }

  Timer? _stateTimer;

  Future<void> sendMessage(String messageText, BuildContext context) async {
    if (isSendingMessage) return;

    setSendingMessage(true);

    final userMessage = ChatMessageModel(
      text: messageText,
      timestamp: DateTime.now(),
      isUser: true,
      messageType: ChatMessageType.none,
      id: null,
      actions: null,
    );

    await addMessage(userMessage);

    setTyping(true);

    final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
    final userName = await sharedPreferencesService.getUserName();
    final name = await sharedPreferencesService.getName();

    final allMedia = await MediaStorage.getAllMedia();
    final data = allMedia.map((e) => e.action).toList();
    data.remove(stateIdle);
    data.remove("portrait");

    data.removeWhere((element) => element.contains("portrait"));

    final data1 = data.map((e) => e.split("-to-").first).toSet().toList();

    try {
      final supabaseService = ref.read(supabaseServiceProvider);
      final response = await supabaseService.post(
        context,
        functionName: 'chats/evangelical/completions',
        body: {
          "UserName": name ?? userName,
          "UserGender": "male",
          "Message": messageText,
          "AvailableEmotions": data1,
        },
      );

      setTyping(false);

      if (response != null) {
        if (response.containsKey('actions')) {
          if (response['actions'].containsKey('emotion')) {
            final stateValue = response['actions']['emotion'];
            final petState = stateValue is String ? stateValue : stateIdle;
            ref.read(chatGifControllerProvider.notifier).setEmotion(petState);
            _stateTimer?.cancel();
            _stateTimer = Timer(Duration(milliseconds: 5000), () {
              ref
                  .read(chatGifControllerProvider.notifier)
                  .setEmotion(stateIdle);
              _stateTimer?.cancel();
            });
          }
        }

        final userMessageId = int.tryParse(
          response['user_message_id']?.toString() ?? '',
        );
        final userMessageModel = response['extra']?['user_message_model'];
        final userActions =
            userMessageModel?['actions'] as Map<String, dynamic>?;

        if (userMessageId != null && state.isNotEmpty) {
          final lastUserMessageIndex = state.lastIndexWhere(
            (msg) => msg.isUser,
          );

          final updatedUserMessage = state.last.copyWith(
            id: userMessageId,
            actions: userActions,
          );

          final keys = _box.keys.toList();
          if (lastUserMessageIndex < keys.length) {
            await _box.put(
              keys[lastUserMessageIndex],
              updatedUserMessage.toJson(),
            );
          }
          final updatedState = [...state];
          updatedState[lastUserMessageIndex] = updatedUserMessage;
          state = updatedState;
        }

        final petMessageId = int.tryParse(response['id']?.toString() ?? '');
        final petActions = response['actions'] as Map<String, dynamic>?;

        final botMessage = ChatMessageModel(
          text: response['pet_response'] ?? 'No response',
          timestamp: DateTime.now(),
          isUser: false,
          messageType: ChatMessageType.none,
          id: petMessageId,
          actions: petActions,
        );

        await addMessage(botMessage);
      }
    } catch (e, stackTrace) {
      log("e:::::::::::::::::::$e");
      log("stackTrace:::::::::::::::::::$stackTrace");
      setTyping(false);
    } finally {
      setSendingMessage(false);
    }
  }

  Future<void> addMessage(ChatMessageModel msg) async {
    await _box.add(msg.toJson());
    state = [...state, msg];
  }

  Future<void> clearMessages() async {
    await _box.clear();
    state = [];
  }

  Future<void> syncMessagesFromServer(BuildContext context) async {
    if (isSyncing) return;

    try {
      isSyncing = true;

      final supabaseService = ref.read(supabaseServiceProvider);
      final response = await supabaseService.get(
        context,
        functionName: 'chats/evangelical',
      );
      if (response is List && response.isNotEmpty) {
        final serverLastMessageId = response.last['id'] as int?;

        if (serverLastMessageId == null) {
          return;
        }

        final localMessages = _box.values
            .map((e) => ChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();

        if (localMessages.isNotEmpty) {
          localMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          final localLastMessageId = localMessages.last.id;
          if (localLastMessageId == serverLastMessageId) {
            return;
          }
        }
        final existingIds = localMessages
            .where((msg) => msg.id != null)
            .map((msg) => msg.id!)
            .toSet();

        final missingMessages = <ChatMessageModel>[];

        for (var msgData in response) {
          final messageId = msgData['id'] as int?;

          if (messageId != null && existingIds.contains(messageId)) {
            continue;
          }

          final actor = msgData['actor'] as String?;
          final isUser = actor == 'user';
          final message = ChatMessageModel(
            id: msgData['id'] as int?,
            text: msgData['content'] as String? ?? '',
            timestamp: DateTime.parse(msgData['created_at'] as String),
            isUser: isUser,
            messageType: ChatMessageType.none,
            actions: msgData['actions'] as Map<String, dynamic>?,
          );
          missingMessages.add(message);
        }

        if (missingMessages.isNotEmpty) {
          missingMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

          for (var message in missingMessages) {
            await _box.add(message.toJson());
          }

          final allMessages = _box.values
              .map(
                (e) => ChatMessageModel.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList();

          allMessages.sort((a, b) => a.timestamp.compareTo(b.timestamp));

          state = allMessages;
        } else {
          log('All messages are up to date');
        }
      }
    } catch (e) {
      log('Error messages: $e');
    } finally {
      isSyncing = false;
    }
  }

  Future<void> updateMessageSaveStatus(int messageIndex, bool isSave) async {
    if (messageIndex < 0 || messageIndex >= state.length) return;
    final updatedMessage = state[messageIndex].copyWith(isSave: isSave);
    final keys = _box.keys.toList();
    if (messageIndex < keys.length) {
      await _box.put(keys[messageIndex], updatedMessage.toJson());
    }
    final updatedState = [...state];
    updatedState[messageIndex] = updatedMessage;
    state = updatedState;
  }
}

final chatViewModelProvider =
    StateNotifierProvider<ChatViewModel, List<ChatMessageModel>>((ref) {
      return ChatViewModel(ref);
    });
