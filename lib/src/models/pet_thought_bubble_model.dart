class PetThoughtBubbleModel {
  final String message;
  final String? type;
  final String? action;

  const PetThoughtBubbleModel({
    required this.message,
    this.type,
    this.action,
  });

  factory PetThoughtBubbleModel.fromJson(Map<String, dynamic> json) {
    return PetThoughtBubbleModel(
      message: (json['Message'] ?? json['message'] ?? '').toString(),
      type: json['Type']?.toString(),
      action: json['Action']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'Message': message,
      if (type != null) 'Type': type,
      if (action != null) 'Action': action,
    };
  }

  bool get hasMessage => message.trim().isNotEmpty;
}

