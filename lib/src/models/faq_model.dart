class FaqModel {
  final int id;
  final DateTime createdAt;
  final String question;
  final String answer;

  FaqModel({
    required this.id,
    required this.createdAt,
    required this.question,
    required this.answer,
  });

  factory FaqModel.fromJson(Map<String, dynamic> json) {
    return FaqModel(
      id: json['id'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
      question: json['question'] as String,
      answer: json['answer'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'created_at': createdAt.toIso8601String(),
      'question': question,
      'answer': answer,
    };
  }
}

