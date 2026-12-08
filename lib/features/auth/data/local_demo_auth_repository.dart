import '../domain/demo_auth_repository.dart';

/// Fixture values only. This is not a durable account or a security boundary.
final class LocalDemoAuthRepository implements DemoAuthRepository {
  const LocalDemoAuthRepository();

  @override
  Future<bool> accepts(String username, String password) async {
    return (username == '0' && password == '0') ||
        (username == 'admin' && password == '1234');
  }
}
