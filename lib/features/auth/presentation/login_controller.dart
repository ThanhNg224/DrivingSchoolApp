import 'package:flutter/foundation.dart';

import '../domain/demo_auth_repository.dart';

enum LoginResult { accepted, rejected, unavailable, ignored }

final class LoginController extends ChangeNotifier {
  LoginController(this._repository);

  final DemoAuthRepository _repository;
  bool _isSubmitting = false;
  bool _disposed = false;

  bool get isSubmitting => _isSubmitting;

  Future<LoginResult> submit(String username, String password) async {
    if (_disposed || _isSubmitting) return LoginResult.ignored;

    _isSubmitting = true;
    notifyListeners();
    try {
      final accepted = await _repository.accepts(username, password);
      if (_disposed) return LoginResult.ignored;
      return accepted ? LoginResult.accepted : LoginResult.rejected;
    } catch (_) {
      return _disposed ? LoginResult.ignored : LoginResult.unavailable;
    } finally {
      if (!_disposed) {
        _isSubmitting = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
