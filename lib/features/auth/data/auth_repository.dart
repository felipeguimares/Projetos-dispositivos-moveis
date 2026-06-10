import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/utils/domain_validator.dart';

/// Result wrapper so the UI never touches FirebaseAuthException directly.
class AuthResult {
  final User? user;
  final String? errorMessage;

  const AuthResult({this.user, this.errorMessage});

  bool get isSuccess => user != null && errorMessage == null;

  factory AuthResult.success(User user) => AuthResult(user: user);

  factory AuthResult.failure(String message) =>
      AuthResult(errorMessage: message);
}

class AuthRepository {
  AuthRepository({FirebaseAuth? auth, GoogleSignIn? googleSignIn})
      : _auth = auth ?? FirebaseAuth.instance,
        _googleSignIn = googleSignIn ?? GoogleSignIn();

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  static const String _domainErrorMessage =
      'Acesso permitido apenas para e-mails ${DomainValidator.allowedDomain}.';

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ── Email / senha ─────────────────────────────────────────────────────

  Future<AuthResult> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        return AuthResult.failure('Não foi possível autenticar. Tente novamente.');
      }

      // Rule DOMAIN: validate after any authentication.
      if (!DomainValidator.isAllowedDomain(user.email)) {
        await signOut();
        return AuthResult.failure(_domainErrorMessage);
      }

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapFirebaseError(e.code));
    } catch (_) {
      return AuthResult.failure('Erro inesperado ao entrar. Tente novamente.');
    }
  }

  Future<AuthResult> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    // Rule DOMAIN: validate before creating the account.
    if (!DomainValidator.isAllowedDomain(email)) {
      return AuthResult.failure(_domainErrorMessage);
    }

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = credential.user;
      if (user == null) {
        return AuthResult.failure('Não foi possível criar a conta. Tente novamente.');
      }

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      return AuthResult.failure(_mapFirebaseError(e.code));
    } catch (_) {
      return AuthResult.failure('Erro inesperado ao criar conta. Tente novamente.');
    }
  }

  // ── Google Sign-In (FIX BUG #1) ───────────────────────────────────────

  Future<AuthResult> signInWithGoogle() async {
    try {
      // 1. Interactive account picker — null means the user cancelled.
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return AuthResult.failure('Login com Google cancelado.');
      }

      // 2. Tokens from the Google session.
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      if (googleAuth.accessToken == null && googleAuth.idToken == null) {
        await _googleSignIn.signOut();
        return AuthResult.failure(
          'Não foi possível obter as credenciais do Google. Tente novamente.',
        );
      }

      // 3. Firebase credential from the Google tokens.
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Firebase sign-in.
      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) {
        await _googleSignIn.signOut();
        return AuthResult.failure('Não foi possível autenticar com o Google.');
      }

      // 5. Rule DOMAIN: reject accounts outside the institutional domain.
      if (!DomainValidator.isAllowedDomain(user.email)) {
        await signOut();
        return AuthResult.failure(_domainErrorMessage);
      }

      return AuthResult.success(user);
    } on FirebaseAuthException catch (e) {
      await _googleSignIn.signOut();
      return AuthResult.failure(_mapFirebaseError(e.code));
    } catch (_) {
      await _googleSignIn.signOut();
      return AuthResult.failure('Erro inesperado no login com Google.');
    }
  }

  // ── Reset de senha (FIX BUG #2) ───────────────────────────────────────

  /// Returns `null` on success, or a user-facing error message.
  Future<String?> sendPasswordResetEmail(String email) async {
    final trimmed = email.trim();

    if (trimmed.isEmpty) {
      return 'Informe seu e-mail institucional.';
    }
    if (!DomainValidator.isAllowedDomain(trimmed)) {
      return _domainErrorMessage;
    }

    try {
      await _auth.sendPasswordResetEmail(email: trimmed);
      return null;
    } on FirebaseAuthException catch (e) {
      return _mapFirebaseError(e.code);
    } catch (_) {
      return 'Erro inesperado ao enviar o e-mail. Tente novamente.';
    }
  }

  // ── Sessão ────────────────────────────────────────────────────────────

  Future<void> signOut() async {
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
  }

  // ── Mapeamento de erros ───────────────────────────────────────────────

  String _mapFirebaseError(String code) {
    switch (code) {
      case 'invalid-email':
        return 'E-mail inválido.';
      case 'user-disabled':
        return 'Esta conta foi desativada.';
      case 'user-not-found':
        return 'Nenhuma conta encontrada para este e-mail.';
      case 'wrong-password':
        return 'Senha incorreta.';
      case 'invalid-credential':
        return 'Credenciais inválidas. Verifique e-mail e senha.';
      case 'email-already-in-use':
        return 'Este e-mail já está em uso.';
      case 'weak-password':
        return 'A senha deve ter pelo menos 6 caracteres.';
      case 'operation-not-allowed':
        return 'Método de login não habilitado no Firebase.';
      case 'too-many-requests':
        return 'Muitas tentativas. Aguarde alguns minutos.';
      case 'network-request-failed':
        return 'Sem conexão com a internet. Verifique sua rede.';
      case 'account-exists-with-different-credential':
        return 'Já existe uma conta com este e-mail usando outro método de login.';
      case 'requires-recent-login':
        return 'Sessão expirada. Entre novamente para continuar.';
      default:
        return 'Erro de autenticação ($code). Tente novamente.';
    }
  }
}
