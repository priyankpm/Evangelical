import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/services/supabase_service.dart';

import '../../common_utility/analytics_provider.dart';

import '../../common_utility/common_utility.dart';
import '../../models/PersonalityQuestion.dart';
import '../../provider.dart';
import '../../services/PersonalityService.dart';

class PersonalityViewModel extends StateNotifier<PersonalityState> {
  PersonalityViewModel(this.ref)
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

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    if (_isDisposed) return;

    state = state.copyWith(loading: true, error: null);

    try {
      final personalityService = ref.read(personalityServiceProvider);
      final response = await personalityService.getPersonalityQuestions();

      print('🔍 Raw API response length: ${response.length}');

      final questions = response.map((q) {
        print('🔍 Processing question: ${q['Question']}');
        print(
          '🔍 Page Number: ${q['Page Number']}, Position: ${q['Position']}',
        );
        print('🔍 Options: ${q['Options']}');
        print(
          '🔍 MinSelections: ${q['MinSelections']}, MaxSelections: ${q['MaxSelections']}',
        );
        return PersonalityQuestion.fromJson(q);
      }).toList();

      questions.sort((a, b) {
        if (a.pageNumber != b.pageNumber) {
          return a.pageNumber.compareTo(b.pageNumber);
        }
        return a.position.compareTo(b.position);
      });

      final selectedOptions = <String, Set<String>>{};
      // Note: We intentionally ignore question.selectedOptions from API
      // to prevent auto-selection on the onboarding screen

      if (!_isDisposed) {
        state = state.copyWith(
          questions: questions,
          selectedOptions: selectedOptions,
          loading: false,
          currentPage: 1,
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

  void nextPage() {
    if (_isDisposed || !state.isPageComplete()) return;

    final nextPage = state.currentPage + 1;
    if (nextPage <= _getMaxPage()) {
      state = state.copyWith(currentPage: nextPage);
    } else {
      // All pages completed, navigate to next screen
      _submitAnswers();
    }
  }

  void previousPage() {
    if (_isDisposed || state.currentPage <= 1) return;

    state = state.copyWith(currentPage: state.currentPage - 1);
  }

  int _getMaxPage() {
    return state.questions.fold<int>(
      0,
      (max, q) => q.pageNumber > max ? q.pageNumber : max,
    );
  }

  Future<void> _submitAnswers() async {
    if (_isDisposed) return;

    final sharedPreferencesService = ref.read(sharedPreferencesServiceProvider);

    final personalityService = ref.read(personalityServiceProvider);
    final payload = _prepareAnswersPayload();

    await personalityService.updatePersonalityAnswers(payload: payload);

    await sharedPreferencesService.setOnboardingCompleted(true);
    AnalyticsProvider.trackTutorialComplete();
    AnalyticsProvider.trackTutorialComplete();
    ref
        .read(navigationServiceProvider)
        .pushNamedAndRemoveUntil(RoutePaths.loadingScreen);
  }

  // Map<String, dynamic> _prepareAnswersPayload() {
  //   final List<Map<String, dynamic>> answersList = [];
  //
  //   for (final entry in state.selectedOptions.entries) {
  //     final prefix = entry.key;
  //     final selectedOptions = entry.value.toList();
  //
  //     // Find the question text
  //     final question = state.questions.firstWhere((q) => q.prefix == prefix);
  //
  //     answersList.add({
  //       'prefix': prefix,
  //       'selected_options': selectedOptions,
  //       'question': question.question,
  //     });
  //   }
  //
  //   return {
  //     'answers': answersList,
  //     'timestamp': DateTime.now().toIso8601String(),
  //   };
  // }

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
        "Entity": question.entity == "user" ? "user" : "pet",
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
