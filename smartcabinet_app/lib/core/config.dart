import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  /// Kunci fitur Pro.
  static const bool enforceProLock = true;

  static const _prefsKey = 'server_url';
  static String _custom = '';

  static String get customUrl => _custom;

  /// Dipanggil sekali di main() sebelum runApp.
  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      _custom = prefs.getString(_prefsKey) ?? '';

      _mqttEnabled = prefs.getBool('mqtt_enabled') ?? false;
      _mqttHost = prefs.getString('mqtt_host') ?? '';
      _mqttPort = prefs.getInt('mqtt_port') ?? 1883;
      _mqttWsPort = prefs.getInt('mqtt_ws_port') ?? 9001;
      _mqttUser = prefs.getString('mqtt_user') ?? '';
      _mqttPass = prefs.getString('mqtt_pass') ?? '';
      _mqttTls = prefs.getBool('mqtt_tls') ?? false;
      _cabinetId = prefs.getString('cabinet_id') ?? 'device1';

      _telemetryTopic = prefs.getString('mqtt_topic_telemetry') ??
          'smartwardrobe/$_cabinetId/telemetry';
      _statusTopic = prefs.getString('mqtt_topic_status') ??
          'smartwardrobe/$_cabinetId/status';
      _onlineTopic = prefs.getString('mqtt_topic_online') ??
          'smartwardrobe/$_cabinetId/online';
      _controlTopic = prefs.getString('mqtt_topic_control') ??
          'smartwardrobe/$_cabinetId/control';
    } catch (_) {
      _custom = '';
    }
  }

  // ================= MQTT (DITERIMA OTOMATIS DARI BACKEND - OPSI A) =================

  static bool _mqttEnabled = false;
  static String _mqttHost = '';
  static int _mqttPort = 1883;
  static int _mqttWsPort = 9001;
  static String _mqttUser = '';
  static String _mqttPass = '';
  static bool _mqttTls = false;
  static String _cabinetId = 'device1';

  static String _telemetryTopic = 'smartwardrobe/device1/telemetry';
  static String _statusTopic = 'smartwardrobe/device1/status';
  static String _onlineTopic = 'smartwardrobe/device1/online';
  static String _controlTopic = 'smartwardrobe/device1/control';

  static bool get mqttEnabled => _mqttEnabled;
  static String get mqttHost => _mqttHost;
  static int get mqttPort => _mqttPort;
  static int get mqttWsPort => _mqttWsPort;
  static String get mqttUser => _mqttUser;
  static String get mqttPass => _mqttPass;
  static bool get mqttTls => _mqttTls;
  static String get cabinetId => _cabinetId;

  static String get telemetryTopic => _telemetryTopic;
  static String get statusTopic => _statusTopic;
  static String get onlineTopic => _onlineTopic;
  static String get controlTopic => _controlTopic;

  static bool _isPrivateOrLocalHost(String host) {
    final h = host.trim().toLowerCase();
    if (h.isEmpty || h == 'localhost' || h == '127.0.0.1' || h == 'node3-mqtt') {
      return true;
    }
    if (h.startsWith('10.') || h.startsWith('192.168.')) return true;
    final m172 = RegExp(r'^172\.(1[6-9]|2[0-9]|3[0-1])\.').hasMatch(h);
    return m172;
  }

  /// Bila aplikasi terhubung ke API publik HTTPS (Cloudflare Tunnel),
  /// jangan menembak IP broker MQTT privat/lokal langsung dari HP (mis. 10.x / 192.168.x),
  /// melainkan gunakan jembatan HTTPS API Laravel agar 100% stabil & sinkron seperti localhost!
  static bool get mqttReady {
    if (!_mqttEnabled) return false;
    final host = _mqttHost.trim();
    if (host.isEmpty) return false;
    if (baseUrl.startsWith('https://') && (!_mqttTls || _isPrivateOrLocalHost(host))) {
      return false;
    }
    return true;
  }

  /// Web menggunakan WebSocket port (default 9001).
  /// Perangkat non-web menggunakan MQTT TCP port (default 1883 / 8883).
  static int get effectiveMqttPort {
    if (kIsWeb) return _mqttWsPort > 0 ? _mqttWsPort : 9001;
    if (_mqttPort > 0) return _mqttPort;
    return _mqttTls ? 8883 : 1883;
  }

  static String get mqttBase => 'smartwardrobe/$_cabinetId';

  /// Menerapkan konfigurasi IoT/MQTT yang dikirim Backend Laravel saat Login / /api/me.
  static Future<void> applyRemoteIotConfig(Map<String, dynamic> iot) async {
    _mqttEnabled = iot['mqtt_enabled'] == true;
    _mqttHost = '${iot['mqtt_host'] ?? ''}'.trim();
    _mqttPort = (iot['mqtt_port'] as num?)?.toInt() ?? 1883;
    _mqttWsPort = (iot['mqtt_ws_port'] as num?)?.toInt() ?? 9001;
    _mqttTls = iot['mqtt_tls'] == true;
    _mqttUser = '${iot['mqtt_username'] ?? ''}'.trim();
    _mqttPass = '${iot['mqtt_password'] ?? ''}';

    final devId = '${iot['device_id'] ?? ''}'.trim();
    if (devId.isNotEmpty) _cabinetId = devId;

    final topics = iot['topics'];
    if (topics is Map) {
      _telemetryTopic =
          '${topics['telemetry'] ?? 'smartwardrobe/$_cabinetId/telemetry'}';
      _statusTopic =
          '${topics['status'] ?? 'smartwardrobe/$_cabinetId/status'}';
      _onlineTopic =
          '${topics['online'] ?? 'smartwardrobe/$_cabinetId/online'}';
      _controlTopic =
          '${topics['control'] ?? 'smartwardrobe/$_cabinetId/control'}';
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('mqtt_enabled', _mqttEnabled);
      await prefs.setString('mqtt_host', _mqttHost);
      await prefs.setInt('mqtt_port', _mqttPort);
      await prefs.setInt('mqtt_ws_port', _mqttWsPort);
      await prefs.setBool('mqtt_tls', _mqttTls);
      await prefs.setString('mqtt_user', _mqttUser);
      await prefs.setString('mqtt_pass', _mqttPass);
      await prefs.setString('cabinet_id', _cabinetId);
      await prefs.setString('mqtt_topic_telemetry', _telemetryTopic);
      await prefs.setString('mqtt_topic_status', _statusTopic);
      await prefs.setString('mqtt_topic_online', _onlineTopic);
      await prefs.setString('mqtt_topic_control', _controlTopic);
    } catch (_) {}
  }

  static Future<void> saveMqtt({
    required bool enabled,
    required String host,
    required int port,
    required String user,
    required String pass,
    required bool tls,
    required String cabinetId,
  }) async {
    _mqttEnabled = enabled;
    _mqttHost = host.trim();
    if (kIsWeb && port > 0) {
      _mqttWsPort = port;
    } else if (port > 0) {
      _mqttPort = port;
    }
    _mqttUser = user.trim();
    _mqttPass = pass;
    _mqttTls = tls;

    final id = cabinetId.trim();
    _cabinetId = id.isEmpty ? 'device1' : id;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('mqtt_enabled', _mqttEnabled);
      await prefs.setString('mqtt_host', _mqttHost);
      await prefs.setInt('mqtt_port', _mqttPort);
      await prefs.setInt('mqtt_ws_port', _mqttWsPort);
      await prefs.setString('mqtt_user', _mqttUser);
      await prefs.setString('mqtt_pass', _mqttPass);
      await prefs.setBool('mqtt_tls', _mqttTls);
      await prefs.setString('cabinet_id', _cabinetId);
    } catch (_) {}
  }

  // ================= SERVER API =================

  static Future<void> setCustomUrl(String raw) async {
    _custom = _normalize(raw);

    try {
      final prefs = await SharedPreferences.getInstance();

      if (_custom.isEmpty) {
        await prefs.remove(_prefsKey);
      } else {
        await prefs.setString(_prefsKey, _custom);
      }
    } catch (_) {}
  }

  static String _normalize(String raw) {
    var url = raw.trim();
    if (url.isEmpty) return '';

    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }

    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }

    if (!url.endsWith('/api')) {
      url = '$url/api';
    }

    return url;
  }

  /// Dapat diisi saat build APK/produksi:
  /// flutter build apk --dart-define=API_URL=http://<IP_VPS>:8000/api
  static const String _builtInApiUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_builtInApiUrl.isNotEmpty) return _normalize(_builtInApiUrl);
    if (_custom.isNotEmpty) return _custom;

    if (kIsWeb) {
      final uri = Uri.base;
      if (uri.port == 8000 || uri.port == 80 || uri.port == 443 || !uri.hasPort) {
        return '${uri.origin}/api';
      }
      final host = uri.host.isEmpty ? 'localhost' : uri.host;
      return '${uri.scheme}://$host:8000/api';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }

    return 'http://127.0.0.1:8000/api';
  }
}
