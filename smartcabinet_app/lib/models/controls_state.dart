class ControlsState {
  final bool lamp; // Lampu pijar
  final bool peltier;
  final bool buzzer;
  final bool fan; // Exhaust fan

  /// Alias kompatibilitas mundur untuk kode/tes lama yang memakai 'led'.
  bool get led => lamp;

  /// true = mode otomatis (Lampu Pijar, Peltier, dan Exhaust Fan diatur sistem),
  /// false = mode manual.
  final bool auto;

  const ControlsState({
    bool? lamp,
    bool led = false,
    this.peltier = false,
    this.buzzer = false,
    this.fan = false,
    this.auto = false,
  }) : lamp = lamp ?? led;

  static bool _asBool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.trim().toLowerCase();
      return s == 'true' || s == '1' || s == 'on' || s == 'high' || s == 'nyala';
    }
    return false;
  }

  factory ControlsState.fromJson(Map<String, dynamic> j) => ControlsState(
        lamp: _asBool(j['lamp'] ?? j['led']),
        peltier: _asBool(j['peltier']),
        buzzer: _asBool(j['buzzer']),
        fan: _asBool(j['fan'] ?? j['exhaust']),
        auto: '${j['mode'] ?? ''}'.trim().toLowerCase() == 'auto',
      );

  /// Menggabungkan pembaruan parsial dari MQTT `/status` tanpa mereset field yang tidak dikirim.
  ControlsState mergeJson(Map<String, dynamic> j) => ControlsState(
        lamp: (j.containsKey('lamp') || j.containsKey('led'))
            ? _asBool(j['lamp'] ?? j['led'])
            : lamp,
        peltier: j.containsKey('peltier') ? _asBool(j['peltier']) : peltier,
        buzzer: j.containsKey('buzzer') ? _asBool(j['buzzer']) : buzzer,
        fan: (j.containsKey('fan') || j.containsKey('exhaust'))
            ? _asBool(j['fan'] ?? j['exhaust'])
            : fan,
        auto: j.containsKey('mode')
            ? '${j['mode']}'.trim().toLowerCase() == 'auto'
            : auto,
      );

  bool operator [](String key) => switch (key) {
        'lamp' || 'led' => lamp,
        'peltier' => peltier,
        'buzzer' => buzzer,
        'fan' => fan,
        _ => false,
      };

  /// Di mode otomatis, seluruh aktuator (termasuk Lampu Pijar saat suhu dingin
  /// atau pintu dibuka) dikendalikan otomatis oleh sistem.
  bool isLocked(String key) => auto;

  ControlsState copyWith(String key, bool value) => ControlsState(
        lamp: (key == 'lamp' || key == 'led') ? value : lamp,
        peltier: key == 'peltier' ? value : peltier,
        buzzer: key == 'buzzer' ? value : buzzer,
        fan: key == 'fan' ? value : fan,
        auto: auto,
      );

  ControlsState withMode(bool auto) => ControlsState(
        lamp: lamp,
        peltier: peltier,
        buzzer: buzzer,
        fan: fan,
        auto: auto,
      );
}
