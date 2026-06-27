import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../common_utility/common_utility.dart';
import '../../models/potrait_confirm_model.dart';
import '../../provider.dart';

class PortraitConfirmViewModel extends StateNotifier<PortraitConfirmModel> {
  PortraitConfirmViewModel(this.ref) : super(PortraitConfirmModel());

  final Ref ref;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> confirmPortrait(
    bool isConfirmed,
    BuildContext context, {
    String? path,
    bool iFromOnStage = false,
  }) async {
    if (_isDisposed) return; // Prevent operations after dispose

    state = state.copyWith(isConfirmed: isConfirmed);

    if (isConfirmed) {
      // Navigate to next screen if confirmed
      // ref.read(navigationServiceProvider).pushNamed(RoutePaths.birthdayScreen);

//       ref
//           .read(navigationServiceProvider)
//           .pushNamed(RoutePaths.learningVoiceScreen);
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      prefsService.setOnboardingState('on-8');
       ref
          .read(navigationServiceProvider)
          .pushNamed(RoutePaths.describeYourSelfScreen);
    } else {
      final prefsService = ref.read(sharedPreferencesServiceProvider);
      await prefsService.setPetImageGenId('');

      ref
          .read(navigationServiceProvider)
          .pushNamed(
            RoutePaths.feedBackScreen,
            arguments: {
              'screeName': 'pet-confirmation',
              'asset': 'chewing',
              'assetPath': path,
              'action': 'portrait',
              'isFromOn': iFromOnStage,
            },
          );
    }
  }
}
