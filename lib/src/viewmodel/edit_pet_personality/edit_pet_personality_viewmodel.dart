import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../models/PersonalityQuestion.dart';
import '../../services/PersonalityService.dart';

class EditPetPersonalityViewModel extends StateNotifier<PersonalityState> {
  EditPetPersonalityViewModel(this.ref)
    : super(
        PersonalityState(
          questions: [],
          selectedOptions: {},
          currentPage: 1,
          loading: true,
        ),
      );

  final Ref ref;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> init() async {
    await _loadQuestionsAndAnswers();
  }

  Future<void> _loadQuestionsAndAnswers() async {
    if (_isDisposed) return;

    state = state.copyWith(loading: true, error: null);

    try {
      final personalityService = ref.read(personalityServiceProvider);

      final questionsResponse = await personalityService
          .getPersonalityQuestions();

      final allQuestions = questionsResponse.map((q) {
        return PersonalityQuestion.fromJson(q);
      }).toList();

      final questions = allQuestions.where((q) => q.entity == 'pet').toList();

      questions.sort((a, b) {
        if (a.pageNumber != b.pageNumber) {
          return a.pageNumber.compareTo(b.pageNumber);
        }
        return a.position.compareTo(b.position);
      });

      final existingAnswers = _extractSelectedOptions(questions);

      if (!_isDisposed) {
        state = state.copyWith(
          questions: questions,
          selectedOptions: existingAnswers,
          loading: false,
          currentPage: 1,
        );
      }
    } catch (e) {
      log('❌ Error loading pet personality data: $e');
      if (!_isDisposed) {
        state = state.copyWith(
          loading: false,
          error: 'Failed to load pet personality data: $e',
        );
      }
    }
  }

  Map<String, Set<String>> _extractSelectedOptions(List<PersonalityQuestion> questions) {
    final Map<String, Set<String>> selections = {};
    for (final question in questions) {
      if (question.selectedOptions.isNotEmpty) {
        selections[question.prefix] = question.selectedOptions.toSet();
      }
    }
    return selections;
  }

  void toggleOption(String prefix, String option) {
    if (_isDisposed) return;

    final currentSelected = {...state.selectedOptions[prefix] ?? {}};

    if (currentSelected.contains(option)) {
      currentSelected.remove(option);
    } else {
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

  Future<bool> submitAnswers(BuildContext context) async {
    if (_isDisposed) return false;

    try {
      final personalityService = ref.read(personalityServiceProvider);
      final payload = _prepareAnswersPayload();


      print("payloadpayload${payload}");

      await personalityService.updatePersonalityAnswers(payload: payload);

      return true;
    } catch (e, stackTrace) {
      debugPrint('❌ Error updating pet personality: $e, ${stackTrace}');
      return false;
    }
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
        "Entity": "pet",
      });
    }

    return answersList;
  }
}

final editPetPersonalityProvider =
    StateNotifierProvider.autoDispose<
      EditPetPersonalityViewModel,
      PersonalityState
    >((ref) => EditPetPersonalityViewModel(ref));

