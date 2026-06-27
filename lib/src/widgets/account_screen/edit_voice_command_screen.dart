import 'dart:developer';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:whiskers_flutter_app/src/provider.dart';
import 'package:whiskers_flutter_app/src/services/SharedPreferencesService.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import 'package:whiskers_flutter_app/src/styles/resources.dart';
import 'package:whiskers_flutter_app/src/styles/utils/app_styles.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/New/continue_button.dart';
import 'package:whiskers_flutter_app/src/widgets/common_widgets/back_button.dart';

import '../../common_utility/route_paths.dart';
import '../../styles/utils/common_constants.dart';

class EditVoiceCommandScreen extends ConsumerStatefulWidget {
  const EditVoiceCommandScreen({super.key});

  @override
  ConsumerState<EditVoiceCommandScreen> createState() =>
      _EditVoiceCommandScreenState();
}

class _EditVoiceCommandScreenState
    extends ConsumerState<EditVoiceCommandScreen> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _recognizedText = "";
  String? _petName;
  late final Resources _res;
  bool isLoading = true;
  bool _isUpdating = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _res = ref.read(resourceProvider);
    _loadPetName();
  }

  Future<void> _loadPetName() async {
    final service = SharedPreferencesService();
    final name = await service.getPetName();
    setState(() {
      _petName = name ?? "Buddy";
      isLoading = false;
    });
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  Future<void> _handleMicPress() async {
    final status = await Permission.microphone.status;

    if (status.isDenied) {
      final result = await Permission.microphone.request();
      if (result.isDenied || result.isPermanentlyDenied) {
        if (mounted) _showPermissionDialog();
        return;
      }
    } else if (status.isPermanentlyDenied) {
      if (mounted) _showPermissionDialog();
      return;
    }

    await _startListening();
  }

  Future<void> _startListening() async {
    bool available = await _speech.initialize(
      onStatus: (status) {
        log("Speech status: $status");
        if (status == "done" || status == "notListening") {
          if (mounted) setState(() => _isListening = false);
        }
      },
      onError: (error) {
        if (mounted) setState(() => _isListening = false);
      },
    );

    if (available) {
      setState(() {
        _isListening = true;
        _recognizedText = "";
      });

      _speech.listen(
        onResult: (result) =>
            setState(() => _recognizedText = result.recognizedWords),
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 3),
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          listenMode: stt.ListenMode.deviceDefault,
        ),
      );
    }
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() => _isListening = false);
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _res.themes.paleGrey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Microphone Permission",
          style: AppTextStyle().commonTextStyle(
            fontSize: 18,
            appFontStyle: AppFontStyle.bold,
            textColor: _res.themes.blackPure,
          ),
        ),
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
        content: Text(
          "Microphone permission is permanently denied. Please enable it in your device settings to use voice recognition.",
          style: AppTextStyle().commonTextStyle(
            textColor: _res.themes.black120,
          ),
        ),
        actionsPadding: const EdgeInsets.all(24),
        actions: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    height: 45,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFFE5E5E5),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        "Cancel",
                        style: AppTextStyle().commonTextStyle(
                          textColor: _res.themes.blackPure,
                          appFontStyle: AppFontStyle.medium,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    openAppSettings();
                  },
                  child: Container(
                    height: 45,
                    decoration: BoxDecoration(
                      gradient: _res.themes.buttonGradient,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFD7A86E).withValues(alpha: 0.3),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        "Open Settings",
                        style: AppTextStyle().commonTextStyle(
                          textColor: _res.themes.blackPure,
                          appFontStyle: AppFontStyle.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(72),
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(appbarBg),
              fit: BoxFit.fill,
            ),
          ),
          child: AppBar(
            toolbarHeight: 72,
            surfaceTintColor: Colors.transparent,
            backgroundColor: Colors.transparent,
            elevation: 0,
            systemOverlayStyle: systemUiOverlayStyle,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: commonBackButton(context),
            title: AppTextStyle().appbarText("Edit your voice",context),
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(loginBg),
            fit: BoxFit.cover,
          ),
        ),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Spacer(),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: _recognizedText.isNotEmpty
                          ? Column(
                              key: const ValueKey("check"),
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: const BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    color: Colors.white,
                                    size: 50,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              key: const ValueKey("instruction"),
                              children: [
                                const SizedBox(height: 20),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 15,
                                  ),
                                  child: Text(
                                    'Hold the mic and repeat the words, “Hi $_petName.”',
                                    style: AppTextStyle().commonTextStyle(
                                      fontSize: 16,
                                      appFontStyle: AppFontStyle.medium,
                                      textColor: _res.themes.blackPure,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                    ),

                    const Spacer(),

                    SizedBox(
                      height: 30,
                      child: _isListening
                          ? const Text(
                              "Listening...",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.red,
                                fontWeight: FontWeight.w600,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),

                    const SizedBox(height: 16),

                    GestureDetector(
                      onLongPressStart: (_) => _handleMicPress(),
                      onLongPressEnd: (_) => _stopListening(),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: _isListening
                              ? Colors.redAccent
                              : Colors.grey[300],
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.mic,
                          color: _isListening ? Colors.white : Colors.black,
                          size: 50,
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),

                    if (_recognizedText.isEmpty)
                      SizedBox(height: 50)
                    else
                      SafeArea(
                        top: false,
                        child: ContinueButton(
                          height: 55,
                          label: _isUpdating ? "Saving..." : "Save",
                          onTap: () async {
                            if (_isUpdating) return;

                            setState(() => _isUpdating = true);

                            try {
                              await ref
                                  .read(sharedPreferencesServiceProvider)
                                  .setLearningScreenText(_recognizedText);

                              await SupabaseService(ref).patch(
                                context,
                                functionName: 'user',
                                body: {"VoiceCommand": _recognizedText},
                              );

                              await Future.delayed(Duration(milliseconds: 500));

                              if (mounted) {
                                ref.read(navigationServiceProvider).goBack();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Voice update successfully'),
                                    backgroundColor: Colors.green,
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'Server Error, Please try again',
                                    ),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              }
                            } finally {
                              if (mounted) {
                                setState(() => _isUpdating = false);
                              }
                            }
                          },
                          loading: _isUpdating,
                          enabled: !_isUpdating,
                        ),
                      ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
      ),
    );
  }
}
