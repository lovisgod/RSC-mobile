import '../../../auth/presentation/bloc/auth_state.dart';

abstract class ShellEvent {
  const ShellEvent();
}

/// Bottom nav positions, matching the IndexedStack order in ShellScreen.
abstract final class ShellTab {
  static const int home = 0;
  static const int orders = 1;
  static const int cart = 2;
  static const int myItems = 3;
  static const int profile = 4;
}

class ShellTabChanged extends ShellEvent {
  final int index;
  const ShellTabChanged(this.index);
}

class ShellAuthStateChanged extends ShellEvent {
  final AuthState authState;
  const ShellAuthStateChanged(this.authState);
}
