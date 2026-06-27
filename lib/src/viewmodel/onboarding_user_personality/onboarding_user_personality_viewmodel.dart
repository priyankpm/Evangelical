import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';

import '../../common_utility/analytics_provider.dart';
import '../../common_utility/common_utility.dart';
import '../../models/PersonalityQuestion.dart';
import '../../provider.dart';
import '../../services/PersonalityService.dart';

const String _userPersonalityAnswersKey = 'user_personality_answers';

class OnboardingUserPersonalityViewModel extends StateNotifier<PersonalityState> {
  OnboardingUserPersonalityViewModel(this.ref)
    : super(
        PersonalityState(
          questions: [],
          selectedOptions: {},
          currentPage: 1,
          loading: true,
        ),
      ) {
    _loadQuestions();
  }

  final Ref ref;
  bool _isDisposed = false;
  bool _isNavigating = false; // Guard to prevent duplicate navigation

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  /// Reset navigation flag when user returns from pet personality screen
  void resetNavigationState() {
    _isNavigating = false;
  }
  Future<void> _loadQuestions() async {
    if (_isDisposed) return;

    state = state.copyWith(loading: true, error: null);

    try {
      final personalityService = ref.read(personalityServiceProvider);
      final response = await personalityService.getPersonalityQuestions();

      print('🔍 Raw API response length: ${response.length}');

      final allQuestions = response.map((q) {
        print('🔍 Processing question: ${q['Question']}');
        print('🔍 Entity: ${q['Entity']}');
        return PersonalityQuestion.fromJson(q);
      }).toList();

      // Filter only user questions for describe yourself screen
      final questions = allQuestions.where((q) => q.entity == 'user').toList();

      print('🔍 Filtered user questions count: ${questions.length}');

      questions.sort((a, b) {
        if (a.pageNumber != b.pageNumber) {
          return a.pageNumber.compareTo(b.pageNumber);
        }
        return a.position.compareTo(b.position);
      });

      // Try to load saved answers from SharedPreferences
      final savedAnswers = await _loadSavedAnswers();

      if (!_isDisposed) {
        state = state.copyWith(
          questions: questions,
          selectedOptions: savedAnswers,
          loading: false,
          currentPage: _getMinPage(questions),
        );
      }
    } catch (e) {
      print('❌ Error loading questions: $e');
      if (!_isDisposed) {
        state = state.copyWith(
          loading: false,
          error: 'Failed to load questions: $e',
        );
      }
    }
  }

  /// Load saved user personality answers from SharedPreferences
  Future<Map<String, Set<String>>> _loadSavedAnswers() async {
    try {
      final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);
      final onboardingState = await sharedPreferencesService.getOnboardingState();
      
      // Only load saved answers if user has already submitted (on-9 state)
      if (onboardingState == 'on-9') {
        final prefs = await SharedPreferences.getInstance();
        final savedJson = prefs.getString(_userPersonalityAnswersKey);
        
        if (savedJson != null && savedJson.isNotEmpty) {
          final Map<String, dynamic> decoded = jsonDecode(savedJson);
          final Map<String, Set<String>> result = {};
          
          decoded.forEach((key, value) {
            if (value is List) {
              result[key] = Set<String>.from(value.map((e) => e.toString()));
            }
          });
          
          print('✅ Loaded saved user answers: $result');
          return result;
        }
      }
    } catch (e) {
      print('❌ Error loading saved answers: $e');
    }
    return {};
  }

  /// Save user personality answers to SharedPreferences
  Future<void> _saveAnswers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final Map<String, List<String>> toSave = {};
      
      state.selectedOptions.forEach((key, value) {
        toSave[key] = value.toList();
      });
      
      await prefs.setString(_userPersonalityAnswersKey, jsonEncode(toSave));
      print('✅ Saved user answers: $toSave');
    } catch (e) {
      print('❌ Error saving answers: $e');
    }
  }

  int _getMinPage(List<PersonalityQuestion> questions) {
    if (questions.isEmpty) return 1;
    return questions.fold<int>(
      questions.first.pageNumber,
      (min, q) => q.pageNumber < min ? q.pageNumber : min,
    );
  }

  void toggleOption(String prefix, String option) {
    if (_isDisposed) return;

    final currentSelected = {...state.selectedOptions[prefix] ?? {}};

    if (currentSelected.contains(option)) {
      currentSelected.remove(option);
    } else {
      // Check max selections constraint
      final question = state.questions.firstWhere((q) => q.prefix == prefix);
      if (question.maxSelections == null ||
          currentSelected.length < question.maxSelections!) {
        currentSelected.add(option);
      }
    }

    final newSelectedOptions = {...state.selectedOptions};
    newSelectedOptions[prefix] = currentSelected;

    state = state.copyWith(selectedOptions: newSelectedOptions);
  }

  Future<void> nextPage() async {
    if (_isDisposed || !state.isPageComplete()) return;

    final nextPage = state.currentPage + 1;
    if (nextPage <= _getMaxPage()) {
      state = state.copyWith(currentPage: nextPage);
    } else {
      // All user pages completed, submit and navigate to pet personality screen
      await _submitUserAnswersAndNavigate();
    }
  }

  void previousPage() {
    if (_isDisposed || state.currentPage <= _getMinPage(state.questions)) return;

    state = state.copyWith(currentPage: state.currentPage - 1);
  }

  int _getMaxPage() {
    return state.questions.fold<int>(
      0,
      (max, q) => q.pageNumber > max ? q.pageNumber : max,
    );
  }

  Future<void> _submitUserAnswersAndNavigate() async {
    if (_isDisposed || _isNavigating) return;
    _isNavigating = true; // Prevent duplicate navigation

    final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);

    final personalityService = ref.read(personalityServiceProvider);
    final payload = _prepareAnswersPayload();

    // Submit user answers
    await personalityService.updatePersonalityAnswers(payload: payload);

    // Save answers locally for restoration when user goes back
    await _saveAnswers();

    // Set onboarding state to on-9 (pet personality screen)
    sharedPreferencesService.setOnboardingState('on-9');
    AnalyticsProvider.trackTutorialStage(9, stageName: 'describe_yourself');

    // Navigate to pet personality screen
    ref
        .read(navigationServiceProvider)
        .pushNamed(RoutePaths.onboardingPetPersonalityScreen);
  }

  List<Map<String, dynamic>> _prepareAnswersPayload() {
    final List<Map<String, dynamic>> answersList = [];

    for (final entry in state.selectedOptions.entries) {
      final prefix = entry.key;
      final selectedOptions = entry.value.toList();

      final question = state.questions.firstWhere((q) => q.prefix == prefix);

      answersList.add({
        "PageNumber": question.pageNumber,
        "Position": question.position,
        "Question": question.question,
        "Version": int.tryParse(question.version),
        "Prefix": question.prefix,
        "Options": selectedOptions,
        "Entity": "user",
      });
    }

    return answersList;
  }

  Future<void> updateStage(BuildContext context, String onboarding) async {
    try {
      final data = await SupabaseService(ref).patch(
        context,
        functionName: 'user',
        body: {"OnboardingStage": onboarding},
      );
      log('==data=====$data');
    } catch (e) {
      log('Error updating frame in Supabase: $e');
    }
  }
}

final onboardingUserPersonalityProvider =
    StateNotifierProvider<
      OnboardingUserPersonalityViewModel,
      PersonalityState
    >((ref) => OnboardingUserPersonalityViewModel(ref));
