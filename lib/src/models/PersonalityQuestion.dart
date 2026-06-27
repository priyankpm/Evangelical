// models/PersonalityQuestion.dart
class PersonalityQuestion {
  final String version;
  final String question;
  final String prefix;
  final int pageNumber;
  final int position;
  final List<String> options;
  final int minSelections;
  final int? maxSelections;
  final String entity;
  final String createdAt;
  final List<String> selectedOptions;

  PersonalityQuestion({
    required this.version,
    required this.question,
    required this.prefix,
    required this.pageNumber,
    required this.position,
    required this.options,
    required this.minSelections,
    this.maxSelections,
    required this.entity,
    required this.createdAt,
    this.selectedOptions = const [],
  });

  factory PersonalityQuestion.fromJson(Map<String, dynamic> json) {
    return PersonalityQuestion(
      version: json['Version'] ?? '0.0.0',
      question: json['Question'] ?? '',
      prefix: json['Prefix'] ?? '',
      pageNumber: json['Page Number'] ?? 1, // Note the space in the key
      position: json['Position'] ?? 0,
      options: List<String>.from(json['Options'] ?? []),
      minSelections: json['MinSelections'] ?? 0,
      maxSelections: json['MaxSelections'],
      entity: json['Entity'] ?? 'user',
      createdAt: json['CreatedAt'] ?? '',
      selectedOptions: List<String>.from(json['SelectedOptions'] ?? []),
    );
  }
}

class PersonalityState {
  final List<PersonalityQuestion> questions;
  final Map<String, Set<String>> selectedOptions;
  final int currentPage;
  final bool loading;
  final String? error;

  PersonalityState({
    required this.questions,
    required this.selectedOptions,
    required this.currentPage,
    required this.loading,
    this.error,
  });

  PersonalityState copyWith({
    List<PersonalityQuestion>? questions,
    Map<String, Set<String>>? selectedOptions,
    int? currentPage,
    bool? loading,
    String? error,
  }) {
    return PersonalityState(
      questions: questions ?? this.questions,
      selectedOptions: selectedOptions ?? this.selectedOptions,
      currentPage: currentPage ?? this.currentPage,
      loading: loading ?? this.loading,
      error: error ?? this.error,
    );
  }

  List<PersonalityQuestion> getCurrentPageQuestions() {
    return questions.where((q) => q.pageNumber == currentPage).toList();
  }

  bool isPageComplete() {
    final pageQuestions = getCurrentPageQuestions();

    for (final question in pageQuestions) {
      final selectedCount = selectedOptions[question.prefix]?.length ?? 0;

      // Check min selections
      if (selectedCount < question.minSelections) {
        return false;
      }

      // Check max selections (if specified)
      if (question.maxSelections != null && selectedCount > question.maxSelections!) {
        return false;
      }
    }

    return true;
  }

  bool isLastPage() {
    if (questions.isEmpty) return true;
    final maxPage = questions.fold<int>(0, (max, q) => q.pageNumber > max ? q.pageNumber : max);
    return currentPage == maxPage;
  }
}