// models/edit_pet_model.dart
class EditPetModel {
  final String? petName;
  final String? month;
  final String? day;
  final String? year;
  final String? gender;
  final bool loading;

  EditPetModel({
    this.petName,
    this.month,
    this.day,
    this.year,
    this.gender,
    this.loading = false,
  });

  EditPetModel copyWith({
    String? petName,
    String? month,
    String? day,
    String? year,
    String? gender,
    bool? loading,
  }) {
    return EditPetModel(
      petName: petName ?? this.petName,
      month: month ?? this.month,
      day: day ?? this.day,
      year: year ?? this.year,
      gender: gender ?? this.gender,
      loading: loading ?? this.loading,
    );
  }

  bool get isComplete =>
      petName != null &&
      petName!.isNotEmpty &&
      month != null &&
      day != null &&
      year != null &&
      gender != null &&
      gender!.isNotEmpty;

  bool get hasChanges {
    // This will be used to check if data has changed
    // For now, we'll check in the viewmodel
    return true;
  }
}

