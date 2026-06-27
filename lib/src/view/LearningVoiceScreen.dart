import 'dart:developer';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';
import '../common_utility/common_utility.dart';
import '../provider.dart';
import '../services/SharedPreferencesService.dart';
import '../styles/resources.dart';
import '../styles/utils/app_styles.dart';
import '../widgets/common_widgets/back_button.dart';

class LearningVoiceScreen extends ConsumerStatefulWidget {
  const LearningVoiceScreen({super.key, required this.isBackButtonVisible});
  final bool isBackButtonVisible;
  @override
  ConsumerState<LearningVoiceScreen> createState() =>
      _LearningVoiceScreenState();
}

class _LearningVoiceScreenState extends ConsumerState<LearningVoiceScreen> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _recognizedText = "";
  String? _petName;
  late final Resources _res;
  bool isLoading = true;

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

  void _navigateToNextScreen() {
    final prefsService = ref.read(sharedPreferencesServiceProvider);
    prefsService.setOnboardingState('on-8');
    ref
        .read(navigationServiceProvider)
        .pushNamed(RoutePaths.describeYourSelfScreen);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        ref.read(navigationServiceProvider).handleOnboardingSystemBack(context, 'on-7');
      },
      child: Scaffold(
        backgroundColor: _res.themes.appbarColor,
        body: SafeArea(
          bottom: false,
        child: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(loginBg),
              fit: BoxFit.cover,
            ),
          ),
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AppBar(
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      leading: widget.isBackButtonVisible
                          ?commonBackButton(
                        context,
                        onPressed: () {if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }else {
                                  // Navigate to previous onboarding screen (on-7 -> portraitConfirmScreen)
                      ref.read(navigationServiceProvider).navigateToPreviousOnboardingScreen('on-7');
                                }
                              },
                            )
                          : SizedBox(),
                      centerTitle: true,
                      title: AppTextStyle().appbarText(
                        "Learning Your Voice",
                        context
                      ),
                    ),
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
                      TextButton(
                        onPressed: _navigateToNextScreen,
                        child: IntrinsicWidth(
                          child: Column(
                            children: [
                              Text(
                                "Skip",
                                textAlign: TextAlign.center,
                                style: AppTextStyle().commonTextStyle(
                                  textColor: _res.themes.blue100,
                                  appFontStyle: AppFontStyle.medium,
                                  fontSize: 17,
                                ),
                              ),
                              Container(height: 1, color: _res.themes.blue100),
                            ],
                          ),
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: () async {
                          // _recognizedText

                          await ref
                              .read(sharedPreferencesServiceProvider)
                              .setLearningScreenText(_recognizedText);

                          await SupabaseService(ref).patch(
                            context,
                            functionName: 'user',
                            body: {"VoiceCommand": _recognizedText},
                          );

                          _navigateToNextScreen();
                        },
                        child: Container(
                          width: 216,
                          height: 50,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFD288), Color(0xFFB15600)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text(
                              "Continue",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),

                    SizedBox(height: MediaQuery.of(context).size.height * 0.06),
                  ],
                ),
        ),
      ),
    ),
    );
  }
}
