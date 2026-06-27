import 'dart:developer';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:whiskers_flutter_app/src/viewmodel/data_sync/media_storage.dart';

import '../../models/edit_pet_model.dart';
import '../../provider.dart';
import '../../services/PetService.dart';

class EditAccountViewModel extends StateNotifier<EditPetModel> {
  EditAccountViewModel(this.ref) : super(EditPetModel());

  final Ref ref;
}
