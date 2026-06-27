import 'package:hooks_riverpod/hooks_riverpod.dart';

class SessionState {
  final bool hasInteractedOnHome;
  final bool hasInteractedOnSleep;

  SessionState({
    this.hasInteractedOnHome = false,
    this.hasInteractedOnSleep = false,
  });

  SessionState copyWith({
    bool? hasInteractedOnHome,
    bool? hasInteractedOnSleep,
  }) {
    return SessionState(
      hasInteractedOnHome: hasInteractedOnHome ?? this.hasInteractedOnHome,
      hasInteractedOnSleep: hasInteractedOnSleep ?? this.hasInteractedOnSleep,
    );
  }
}

class SessionNotifier extends StateNotifier<SessionState> {
  SessionNotifier() : super(SessionState());

  void setInteractedOnHome() {
    state = state.copyWith(hasInteractedOnHome: true);
  }

  void setInteractedOnSleep() {
    state = state.copyWith(hasInteractedOnSleep: true);
  }
}

final sessionProvider = StateNotifierProvider<SessionNotifier, SessionState>((ref) {
  return SessionNotifier();
});
