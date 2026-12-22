class AccountState {
  final bool googleAvailable;
  final String userId;
  final String? email;
  final String? displayName;
  final String? avatarUrl;

  const AccountState({
    required this.googleAvailable,
    this.userId = 'local',
    this.email,
    this.displayName,
    this.avatarUrl,
  });

  bool get isSignedIn => userId != 'local';
}

enum AccountFailureCode { unavailable, authentication, pendingChanges, logout }

class AccountFailure implements Exception {
  final AccountFailureCode code;

  const AccountFailure(this.code);

  @override
  String toString() => switch (code) {
    AccountFailureCode.unavailable => 'Google Sign-In belum tersedia.',
    AccountFailureCode.authentication => 'Google Sign-In gagal.',
    AccountFailureCode.pendingChanges => 'Ada perubahan yang belum tersinkron.',
    AccountFailureCode.logout => 'Pembersihan akun belum selesai.',
  };
}
