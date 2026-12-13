enum SocialAuthProvider { kakao, apple }

enum SocialAuthFailureReason {
  cancelled,
  notConfigured,
  missingIdToken,
  providerFailed,
  supabaseSessionFailed,
  unsupportedPlatform,
}

class SocialAuthFailure implements Exception {
  static const appleSignupDisabled = 'A-SIGNUP';

  const SocialAuthFailure(
    this.reason, {
    this.message,
    this.diagnosticCode,
    this.cause,
    this.stackTrace,
  });

  final SocialAuthFailureReason reason;
  final String? message;
  final String? diagnosticCode;
  final Object? cause;
  final StackTrace? stackTrace;

  bool get isCancelled => reason == SocialAuthFailureReason.cancelled;

  @override
  String toString() {
    final detail = message == null ? '' : ': $message';
    return 'SocialAuthFailure($reason$detail)';
  }
}
