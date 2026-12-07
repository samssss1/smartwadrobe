class ControlsState {
  final bool lamp; // Lampu pijar
  final bool peltier;
  final bool buzzer;
  final bool fan; // Exhaust fan

  /// Alias kompatibilitas mundur untuk kode/tes lama yang memakai 'led'.
  bool get led => lamp;

  /// true = mode otomatis (Peltier, Buzzer, dan Exhaust Fan diatur sistem
  /// berdasarkan batas di Pengaturan), false = mode manual.
  final bool auto;

  const ControlsState({
    bool? lamp,
    bool led = false,
    this.peltier = false,
    this.buzzer = false,
    this.fan = false,
    this.auto = false,
  }) : lamp = lamp ?? led;

  factory ControlsState.fromJson(Map<String, dynamic> j) => ControlsState(
        lamp: (j['lamp'] ?? j['led']) == true,
        peltier: j['peltier'] == true,
        buzzer: j['buzzer'] == true,
        fan: j['fan'] == true,
        auto: j['mode'] == 'auto',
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
