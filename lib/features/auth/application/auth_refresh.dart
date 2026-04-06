import 'package:flutter/foundation.dart';

/// Drives [GoRouter] redirect via [refreshListenable] until OIDC session is wired.
class AuthRefresh extends ChangeNotifier {
  bool _signedIn = false;

  bool get signedIn => _signedIn;

  void setSignedIn(bool value) {
    if (_signedIn == value) return;
    _signedIn = value;
    notifyListeners();
  }
}
