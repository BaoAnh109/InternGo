import 'package:firebase_auth/firebase_auth.dart' as firebase;

import '../../core/network/api_client.dart';
import 'auth_models.dart';

class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;
}

abstract interface class AuthGateway {
  Stream<firebase.User?> get authStateChanges;

  firebase.User? get currentUser;

  Future<AccountSession> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  });

  Future<void> signIn({required String email, required String password});

  Future<AccountSession> loadCurrentAccount(firebase.User user);

  Future<void> signOut();

  Future<void> requestPasswordReset(String email);

  Future<void> completePasswordReset({
    required String email,
    required String code,
    required String newPassword,
  });
}

class FirebaseAuthRepository implements AuthGateway {
  FirebaseAuthRepository(this._auth, this._apiClient);

  final firebase.FirebaseAuth _auth;
  final ApiClient _apiClient;

  @override
  Stream<firebase.User?> get authStateChanges => _auth.authStateChanges();

  @override
  firebase.User? get currentUser => _auth.currentUser;

  @override
  Future<AccountSession> register({
    required String email,
    required String password,
    required String fullName,
    required UserRole role,
    String? phone,
  }) async {
    try {
      final current = _auth.currentUser;
      final user =
          current ??
          (await _auth.createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          )).user;
      if (user == null) {
        throw const AuthFailure('Không thể tạo tài khoản Firebase.');
      }
      if (user.email?.trim().toLowerCase() != email.trim().toLowerCase()) {
        throw const AuthFailure(
          'Hãy đăng xuất để đăng ký bằng địa chỉ email khác.',
        );
      }
      await user.updateDisplayName(fullName.trim());
      final token = await _idToken(user);
      try {
        return await _apiClient.register(
          idToken: token,
          role: role,
          fullName: fullName,
          phone: phone,
        );
      } on ApiFailure catch (failure) {
        if (failure.code == 'RESOURCE_CONFLICT') {
          return await _apiClient.currentAccount(token);
        }
        rethrow;
      }
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthFailure(_firebaseMessage(error.code));
    } on ApiFailure catch (error) {
      throw AuthFailure(error.message);
    }
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthFailure('Không thể xác thực tài khoản.');
      }
    } on firebase.FirebaseAuthException catch (error) {
      throw AuthFailure(_firebaseMessage(error.code));
    } on ApiFailure catch (error) {
      throw AuthFailure(error.message);
    }
  }

  @override
  Future<AccountSession> loadCurrentAccount(firebase.User user) async {
    return _apiClient.currentAccount(await _idToken(user));
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> requestPasswordReset(String email) async {
    try {
      await _apiClient.requestPasswordReset(email);
    } on ApiFailure catch (error) {
      throw AuthFailure(error.message);
    }
  }

  @override
  Future<void> completePasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      await _apiClient.completePasswordReset(
        email: email,
        code: code,
        newPassword: newPassword,
      );
    } on ApiFailure catch (error) {
      throw AuthFailure(error.message);
    }
  }

  Future<String> _idToken(firebase.User user) async {
    final token = await user.getIdToken();
    if (token == null || token.isEmpty) {
      throw const AuthFailure('Không nhận được phiên đăng nhập hợp lệ.');
    }
    return token;
  }

  String _firebaseMessage(String code) => switch (code) {
    'invalid-credential' ||
    'user-not-found' ||
    'wrong-password' => 'Email hoặc mật khẩu không chính xác.',
    'email-already-in-use' => 'Email này đã được đăng ký.',
    'invalid-email' => 'Địa chỉ email không hợp lệ.',
    'weak-password' => 'Mật khẩu phải có ít nhất 8 ký tự.',
    'too-many-requests' =>
      'Bạn đã thử quá nhiều lần. Vui lòng chờ rồi thử lại.',
    'network-request-failed' => 'Không thể kết nối. Kiểm tra mạng rồi thử lại.',
    'user-disabled' => 'Tài khoản Firebase đã bị vô hiệu hóa.',
    _ => 'Không thể xác thực tài khoản. Vui lòng thử lại.',
  };
}
