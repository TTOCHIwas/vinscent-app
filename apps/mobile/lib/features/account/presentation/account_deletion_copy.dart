import '../data/account_deletion_repository.dart';

const sharedAccountDeletionMessage =
    '계정과 두 사람이 함께 만든 카드, 녹음, 답변, 캐릭터, 일정, AI 데이터가 '
    '모두 영구 삭제돼요. 상대방 계정은 유지되지만 커플 연결은 해제되며, '
    '삭제한 데이터는 복구할 수 없어요';

const personalAccountDeletionMessage =
    '계정과 저장된 정보가 영구 삭제돼요. 보관 중인 커플 기록도 함께 삭제되며, 삭제한 데이터는 복구할 수 없어요.';

String accountDeletionFailureMessage(AccountDeletionFailureReason? reason) {
  return switch (reason) {
    AccountDeletionFailureReason.configMissing => '서비스 설정을 확인해 주세요',
    AccountDeletionFailureReason.sessionExpired => '로그인 세션이 만료됐어요. 다시 로그인해 주세요',
    AccountDeletionFailureReason.reauthenticationRequired =>
      'Apple 로그인 확인이 필요해요. 다시 시도해 주세요',
    AccountDeletionFailureReason.reauthenticationCancelled =>
      'Apple 로그인 확인을 취소했어요',
    AccountDeletionFailureReason.reauthenticationFailed =>
      'Apple 로그인 확인을 완료하지 못했어요. 다시 시도해 주세요',
    AccountDeletionFailureReason.requestTimeout => '요청 시간이 초과됐어요. 다시 시도해 주세요',
    AccountDeletionFailureReason.requestFailed ||
    AccountDeletionFailureReason.invalidResponse ||
    AccountDeletionFailureReason.unknown ||
    null => '계정을 삭제하지 못했어요. 잠시 후 다시 시도해 주세요',
  };
}
