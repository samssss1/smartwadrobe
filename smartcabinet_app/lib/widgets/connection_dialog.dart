import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:provider/provider.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';

/// Dialog "Koneksi Server": alamat API (Laravel) dan broker MQTT.
/// Dipakai di halaman masuk dan di menu Profil.
Future<void> showConnectionDialog(BuildContext context) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => const _ConnectionDialog(),
  );
  if (saved == true && context.mounted) {
    final loggedIn = context.read<AuthProvider>().isLoggedIn;
    if (loggedIn) context.read<DashboardProvider>().start(); // sambung ulang
  }
}

class _ConnectionDialog extends StatefulWidget {
  const _ConnectionDialog();

  @override
  State<_ConnectionDialog> createState() => _ConnectionDialogState();
}

class _ConnectionDialogState extends State<_ConnectionDialog> {
  late final TextEditingController _api =
      TextEditingController(text: AppConfig.customUrl);
  late final TextEditingController _host =
      TextEditingController(text: AppConfig.mqttHost);
  late final TextEditingController _port = TextEditingController(
      text: AppConfig.mqttPort > 0 ? '${AppConfig.mqttPort}' : '');
  late final TextEditingController _user =
      TextEditingController(text: AppConfig.mqttUser);
  late final TextEditingController _pass =
      TextEditingController(text: AppConfig.mqttPass);
  late final TextEditingController _cabinet =
      TextEditingController(text: AppConfig.cabinetId);

  late bool _mqttOn = AppConfig.mqttEnabled;
  late bool _tls = AppConfig.mqttTls;
  bool _hidePass = true;

  @override
  void dispose() {
    for (final c in [_api, _host, _port, _user, _pass, _cabinet]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final nav = Navigator.of(context);
    await AppConfig.setCustomUrl(_api.text);
    await AppConfig.saveMqtt(
      enabled: _mqttOn,
      host: _host.text,
      port: int.tryParse(_port.text.trim()) ?? 0,
      user: _user.text,
      pass: _pass.text,
      tls: _tls,
      cabinetId: _cabinet.text,
    );
    nav.pop(true);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(t,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final defaultPort = kIsWeb ? '9001' : (_tls ? '8883' : '1883');

    return AlertDialog(
      title: const Text('Koneksi Server'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _label('Server API (Laravel)'),
              TextField(
                controller: _api,
                keyboardType: TextInputType.url,
                decoration:
                    const InputDecoration(hintText: 'http://192.168.1.10:8000'),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Saat ini: ${AppConfig.baseUrl}',
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.muted)),
              ),
              const SizedBox(height: 8),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _mqttOn,
                onChanged: (v) => setState(() => _mqttOn = v),
                title: const Text('Pakai MQTT (real-time)',
                    style:
                        TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                subtitle: const Text(
                    'Data sensor dan kontrol langsung lewat broker. Kalau mati, memakai API.',
                    style: TextStyle(fontSize: 11.5)),
              ),
              if (_mqttOn) ...[
                _label('Alamat broker'),
                TextField(
                  controller: _host,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                      hintText: '192.168.1.10 atau broker.contoh.com'),
                ),
                _label(kIsWeb ? 'Port WebSocket' : 'Port MQTT'),
                TextField(
                  controller: _port,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(hintText: 'Bawaan: $defaultPort'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _tls,
                  onChanged: (v) => setState(() => _tls = v),
                  title: const Text('Gunakan TLS (terenkripsi)',
                      style: TextStyle(fontSize: 13)),
                ),
                _label('Username (opsional)'),
                TextField(controller: _user),
                _label('Password (opsional)'),
                TextField(
                  controller: _pass,
                  obscureText: _hidePass,
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      icon: Icon(_hidePass
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setState(() => _hidePass = !_hidePass),
                    ),
                  ),
                ),
                _label('ID lemari'),
                TextField(
                  controller: _cabinet,
                  decoration: const InputDecoration(hintText: 'cabinet01'),
                ),
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                      'Harus sama dengan ID lemari di ESP. Topic: smartcabinet/{ID}/...',
                      style: TextStyle(fontSize: 11.5, color: AppColors.muted)),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal')),
        TextButton(onPressed: _save, child: const Text('Simpan')),
      ],
    );
  }
}
