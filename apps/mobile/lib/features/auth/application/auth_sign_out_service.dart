abstract interface class AuthSignOutCleanup {
  Future<void> run();
}

class AuthSignOutService {
  const AuthSignOutService({required this._cleanup, required this._signOut});

  final AuthSignOutCleanup _cleanup;
  final Future<void> Function() _signOut;

  Future<void> execute() async {
    try {
      await _cleanup.run();
    } catch (_) {}

    await _signOut();
  }
}
