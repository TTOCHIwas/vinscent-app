/// Prefer removing the server binding while the old session is still valid.
/// Invalidate the FCM token if the lookup or the authenticated RPC fails.
class DevicePushCleanup {
  const DevicePushCleanup({
    required this.readToken,
    required this.deactivate,
    required this.deleteToken,
  });

  final Future<String?> Function() readToken;
  final Future<void> Function(String) deactivate;
  final Future<void> Function() deleteToken;

  Future<void> run() async {
    try {
      final token = await readToken().timeout(const Duration(seconds: 5));
      if (token != null && token.isNotEmpty) {
        await deactivate(token);
        return;
      }
    } on Exception {
      // Continue with device-side cleanup even if the server is unreachable.
    }
    await deleteToken().timeout(const Duration(seconds: 5));
  }
}
