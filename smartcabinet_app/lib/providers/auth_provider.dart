import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/plan.dart';
import '../models/billing_item.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';

class SavedQuickAccount {
  final String name;
  final String username;
  final String email;
  final String? avatarUrl;
  final String loginKey;
  final String secret;

  const SavedQuickAccount({
    required this.name,
    required this.username,
    required this.email,
    required this.avatarUrl,
    required this.loginKey,
    required this.secret,
  });
}

class AuthProvider extends ChangeNotifier {
  final _api = ApiService();

  AuthProvider() {
    ApiService.onUnauthorized = () {
      logout();
    };
  }

  UserModel? user;
  UserModel? _pendingUser;
  String? _token;
  SavedQuickAccount? savedAccount;

  bool initializing = true;
  bool loading = false;
  String? error;

  bool get isLoggedIn => user != null;
  String? get token => _token;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    await _loadSavedAccount(prefs);
    _token = prefs.getString('token');
    if (_token != null) {
      try {
        user = await _api.me(_token!);
      } catch (_) {
        _token = null;
        await prefs.remove('token');
      }
    }
    initializing = false;
    notifyListeners();
  }

  Future<void> _loadSavedAccount(SharedPreferences prefs) async {
    final loginKey = prefs.getString('quick_login_key');
    final secret = prefs.getString('quick_login_secret');
    final name = prefs.getString('quick_name');
    if (loginKey != null &&
        loginKey.isNotEmpty &&
        secret != null &&
        secret.isNotEmpty &&
        name != null) {
      savedAccount = SavedQuickAccount(
        name: name,
        username: prefs.getString('quick_username') ?? loginKey,
        email: prefs.getString('quick_email') ?? '',
        avatarUrl: prefs.getString('quick_avatar'),
        loginKey: loginKey,
        secret: secret,
      );
    } else {
      savedAccount = null;
    }
  }

  Future<void> _persistQuickAccount(
    SharedPreferences prefs,
    UserModel u,
    String loginKey,
    String password,
  ) async {
    await prefs.setString('quick_name', u.name);
    await prefs.setString('quick_username', u.username);
    await prefs.setString('quick_email', u.email);
    if (u.avatarUrl != null) {
      await prefs.setString('quick_avatar', u.avatarUrl!);
    } else {
      await prefs.remove('quick_avatar');
    }
    await prefs.setString('quick_login_key', loginKey.trim());
    await prefs.setString('quick_login_secret', password);
    await _loadSavedAccount(prefs);
  }

  Future<void> forgetSavedAccount() async {
    savedAccount = null;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('quick_name');
      await prefs.remove('quick_username');
      await prefs.remove('quick_email');
      await prefs.remove('quick_avatar');
      await prefs.remove('quick_login_key');
      await prefs.remove('quick_login_secret');
    } catch (_) {}
  }

  /// Menyelesaikan transisi login setelah animasi centang hijau di tombol selesai.
  void completePendingLogin() {
    if (_pendingUser != null) {
      user = _pendingUser;
      _pendingUser = null;
      notifyListeners();
    }
  }

  Future<bool> _auth(
    Future<AuthResult> Function() call, {
    bool remember = true,
    bool deferGate = false,
    String? saveLoginKey,
    String? saveSecret,
  }) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final r = await call();
      _token = r.token;
      UserModel resolvedUser;
      try {
        resolvedUser = await _api.me(r.token);
      } catch (_) {
        resolvedUser = r.user;
      }

      final prefs = await SharedPreferences.getInstance();
      if (remember) {
        await prefs.setString('token', r.token);
      } else {
        await prefs.remove('token');
      }

      if (saveLoginKey != null && saveSecret != null && remember) {
        await _persistQuickAccount(prefs, resolvedUser, saveLoginKey, saveSecret);
      }

      if (deferGate) {
        _pendingUser = resolvedUser;
      } else {
        user = resolvedUser;
      }
      return true;
    } on ApiException catch (e) {
      error = e.message;
      return false;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> login(
    String login,
    String password, {
    bool remember = true,
    bool deferGate = false,
  }) =>
      _auth(
        () => _api.login(login.trim(), password),
        remember: remember,
        deferGate: deferGate,
        saveLoginKey: login.trim(),
        saveSecret: password,
      );

  Future<bool> quickLogin({bool deferGate = false}) async {
    final acc = savedAccount;
    if (acc == null) return false;
    return login(
      acc.loginKey,
      acc.secret,
      remember: true,
      deferGate: deferGate,
    );
  }

  Future<bool> register({
    required String name,
    required String username,
    required String email,
    required String password,
    bool deferGate = false,
  }) =>
      _auth(
        () => _api.register(
          name: name.trim(),
          username: username.trim(),
          email: email.trim(),
          password: password,
        ),
        remember: true,
        deferGate: deferGate,
        saveLoginKey: email.trim(),
        saveSecret: password,
      );

  Future<void> logout() async {
    if (_token != null) {
      try {
        await _api.logout(_token!);
      } catch (_) {}
    }
    _token = null;
    _pendingUser = null;
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await _loadSavedAccount(prefs);
    notifyListeners();
  }

  /// Mengembalikan pesan error, atau null kalau berhasil.
  Future<String?> _sub(Future<UserModel> Function(String token) call) async {
    final t = _token;
    if (t == null) return 'Belum masuk.';
    try {
      user = await call(t);
      final pm = user?.paymentMethod;
      if (pm != null && kPaymentMethods.contains(pm)) {
        selectedPayment.value = pm;
      }
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<String?> subscribe({
    required String tier,
    required String audience,
    required int months,
    required String paymentMethod,
  }) =>
      _sub(
        (t) => _api.subscribe(
          t,
          tier: tier,
          audience: audience,
          months: months,
          paymentMethod: paymentMethod,
        ),
      );
  Future<String?> cancelSubscription() => _sub(_api.cancelSubscription);
  Future<String?> resetDemo() => _sub(_api.resetDemo);
  Future<String?> simulateRenewal() => _sub(_api.simulateRenewal);

  Future<String?> uploadPhoto(Uint8List bytes, String filename) =>
      _sub((t) => _api.uploadAvatar(t, bytes, filename));
  Future<String?> removePhoto() => _sub(_api.removeAvatar);

  Future<String?> updateProfile({
    required String name,
    required String username,
  }) =>
      _sub(
        (t) => _api.updateProfile(
          t,
          name: name.trim(),
          username: username.trim(),
        ),
      );

  Future<List<BillingItem>> billing() async {
    final t = _token;
    if (t == null) return [];
    return _api.billing(t);
  }

  void clearError() {
    error = null;
    notifyListeners();
  }
}
