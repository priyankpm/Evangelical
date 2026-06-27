class PetTypeModel {
  final String? selectedPet;
  final bool isPreset;
  PetTypeModel({this.selectedPet, this.isPreset = false});

  PetTypeModel copyWith({String? selectedPet, bool? isPreset}) {
    return PetTypeModel(
      selectedPet: selectedPet ?? this.selectedPet,
      isPreset: isPreset ?? this.isPreset,
    );
  }

  String? getApiPetType() {
    if (selectedPet == null) return null;
    switch (selectedPet) {
      case 'Dalmatian':
        return 'dog-preset-dalmatian';
      case 'Golden Retriever':
        return 'dog-preset-golden-retriever';
      case 'Tabby Cat':
        return 'cat-preset-orange-cat';
      case 'Bengal Cat':
        return 'cat-preset-brown-cat';
      case 'Dog':
        return 'dog';
      case 'Cat':
        return 'cat';
      default:
        return selectedPet?.toLowerCase();
    }
  }
}