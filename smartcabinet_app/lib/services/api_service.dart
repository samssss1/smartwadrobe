import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../core/config.dart';
import '../models/billing_item.dart';
import '../models/controls_state.dart';
import '../models/history_data.dart';
import '../models/settings_model.dart';
import '../models/sensor_data.dart';
import '../models/user_model.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

class AuthResult {
  final UserModel user;
  final String token;
  AuthResult(this.user, this.token);
}

class ApiService {
  static void Function()? onUnauthorized;

  Map<String, String> _headers([String? token]) => {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      };

  String _translate(String m) {
    if (m.contains('already been taken')) {
      if (m.contains('email')) return 'Email sudah terdaftar.';
      if (m.contains('username')) return 'Username sudah dipakai.';
      return 'Data sudah dipakai.';
    }
    return m;
  }

  Future<Map<String, dynamic>> _send(
      Future<http.Response> Function() call) async {
    try {
      final res = await call().timeout(const Duration(seconds: 15));
      final body = res.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode >= 200 && res.statusCode < 300) return body;

      if (res.statusCode == 422 && body['errors'] is Map) {
        final first = (body['errors'] as Map).values.first;
        throw ApiException(_translate(
            first is List && first.isNotEmpty ? '${first.first}' : 'Data tidak valid'));
      }
      if (res.statusCode == 401) {
        onUnauthorized?.call();
        throw ApiException('Sesi berakhir, silakan masuk lagi.');
      }
      throw ApiException(
          body['message']?.toString() ?? 'Terjadi kesalahan (${res.statusCode})');
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException('Server tidak merespons. Coba lagi.');
    } catch (_) {
      throw ApiException(
          'Tidak bisa terhubung ke server. Pastikan Laravel sedang berjalan.');
    }
  }

  Uri _u(String path) => Uri.parse('${AppConfig.baseUrl}$path');

  Future<void> _syncIot(Map<String, dynamic> body) async {
    final iot = body['iot'];
    if (iot is Map<String, dynamic>) {
      await AppConfig.applyRemoteIotConfig(iot);
    } else if (iot is Map) {
      await AppConfig.applyRemoteIotConfig(Map<String, dynamic>.from(iot));
    }
  }

  Future<AuthResult> register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) async {
    final b = await _send(() => http.post(_u('/register'),
        headers: _headers(),
        body: jsonEncode({
          'name': name,
          'username': username,
          'email': email,
          'password': password,
        })));
    await _syncIot(b);
    return AuthResult(UserModel.fromJson(b['user']), b['token'] as String);
  }

  Future<AuthResult> login(String login, String password) async {
    final b = await _send(() => http.post(_u('/login'),
        headers: _headers(),
        body: jsonEncode({'login': login, 'password': password})));
    await _syncIot(b);
    return AuthResult(UserModel.fromJson(b['user']), b['token'] as String);
  }

  /// Mengirim kode reset 6 digit ke email; mengembalikan debug_code bila APP_DEBUG aktif.
  Future<String?> forgotPassword(String email) async {
    final b = await _send(() => http.post(_u('/forgot-password'),
        headers: _headers(),
        body: jsonEncode({'email': email.trim()})));
    return b['debug_code']?.toString();
  }

  Future<void> verifyResetCode(String email, String code) async {
    await _send(() => http.post(_u('/verify-reset-code'),
        headers: _headers(),
        body: jsonEncode({'email': email.trim(), 'code': code.trim()})));
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
  }) async {
    await _send(() => http.post(_u('/reset-password'),
        headers: _headers(),
        body: jsonEncode({
          'email': email.trim(),
          'code': code.trim(),
          'password': password,
        })));
  }

  Future<UserModel> me(String token) async {
    final b = await _send(() => http.get(_u('/me'), headers: _headers(token)));
    await _syncIot(b);
    return UserModel.fromJson(b['user']);
  }

  Future<void> logout(String token) async {
    await _send(() => http.post(_u('/logout'), headers: _headers(token)));
  }

  Future<SensorData> sensors(String token) async {
    final b =
        await _send(() => http.get(_u('/sensors'), headers: _headers(token)));
    return SensorData.fromJson(b);
  }

  Future<ControlsState> controls(String token) async {
    final b =
        await _send(() => http.get(_u('/controls'), headers: _headers(token)));
    return ControlsState.fromJson(b);
  }

  Future<UserModel> uploadAvatar(
      String token, Uint8List bytes, String filename) async {
    final b = await _send(() async {
      final req = http.MultipartRequest('POST', _u('/profile/photo'))
        ..headers['Accept'] = 'application/json'
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(
            http.MultipartFile.fromBytes('photo', bytes, filename: filename));
      final streamed = await req.send();
      return http.Response.fromStream(streamed);
    });
    return UserModel.fromJson(b['user']);
  }

  Future<UserModel> removeAvatar(String token) async {
    final b = await _send(
        () => http.delete(_u('/profile/photo'), headers: _headers(token)));
    return UserModel.fromJson(b['user']);
  }

  Future<UserModel> updateProfile(String token,
      {required String name, required String username}) async {
    final b = await _send(() => http.put(_u('/profile'),
        headers: _headers(token),
        body: jsonEncode({'name': name, 'username': username})));
    return UserModel.fromJson(b['user']);
  }

  /// Khusus demo: majukan masa langganan 1 bulan (memicu perpanjangan).
  Future<UserModel> simulateRenewal(String token) async {
    final b = await _send(() => http.post(_u('/subscription/simulate-renewal'),
        headers: _headers(token)));
    return UserModel.fromJson(b['user']);
  }

  Future<UserModel> subscribe(
    String token, {
    required String tier,
    required String audience,
    required int months,
    required String paymentMethod,
  }) async {
    final b = await _send(
      () => http.post(
        _u('/subscription'),
        headers: _headers(token),
        body: jsonEncode({
          'tier': tier,
          'audience': audience,
          'months': months,
          'payment_method': paymentMethod,
        }),
      ),
    );
    return UserModel.fromJson(b['user']);
  }

  Future<UserModel> cancelSubscription(String token) async {
    final b = await _send(
        () => http.delete(_u('/subscription'), headers: _headers(token)));
    return UserModel.fromJson(b['user']);
  }

  /// Khusus demo: kembalikan akun ke non-Pro dan hapus riwayat tagihan.
  Future<UserModel> resetDemo(String token) async {
    final b = await _send(() =>
        http.post(_u('/subscription/reset'), headers: _headers(token)));
    return UserModel.fromJson(b['user']);
  }

  Future<List<BillingItem>> billing(String token) async {
    final b =
        await _send(() => http.get(_u('/billing'), headers: _headers(token)));
    return (b['items'] as List)
        .map((e) => BillingItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ControlsState> setMode(String token, bool auto) async {
    final b = await _send(() => http.put(_u('/mode'),
        headers: _headers(token),
        body: jsonEncode({'mode': auto ? 'auto' : 'manual'})));
    return ControlsState.fromJson(b);
  }

  Future<ControlsState> setControl(
      String token, String device, bool state) async {
    final b = await _send(() => http.put(_u('/controls/$device'),
        headers: _headers(token), body: jsonEncode({'state': state})));
    return ControlsState.fromJson(b);
  }

  Future<HistoryData> history(String token, int days, String sensor) async {
    final b = await _send(() => http.get(
        _u('/history?days=$days&sensor=$sensor'),
        headers: _headers(token)));
    return HistoryData.fromJson(b);
  }

  Future<SettingsModel> settings(String token) async {
    final b =
        await _send(() => http.get(_u('/settings'), headers: _headers(token)));
    return SettingsModel.fromJson(b);
  }

  Future<SettingsModel> saveSettings(String token, SettingsModel s) async {
    final b = await _send(() => http.put(_u('/settings'),
        headers: _headers(token), body: jsonEncode(s.toJson())));
    return SettingsModel.fromJson(b);
  }
}
