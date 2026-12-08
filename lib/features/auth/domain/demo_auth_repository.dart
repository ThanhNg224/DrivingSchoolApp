abstract interface class DemoAuthRepository {
  Future<bool> accepts(String username, String password);
}
