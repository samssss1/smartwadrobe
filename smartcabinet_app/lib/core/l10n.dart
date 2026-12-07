import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';
import '../providers/preferences_provider.dart';

/// Kamus terjemahan dwibahasa (ID & EN) sesuai desain Figma Smart-Wardrobe.
class S {
  final bool en;
  const S(this.en);

  static S of(BuildContext context) {
    try {
      return S(context.watch<PreferencesProvider>().isEn);
    } catch (_) {
      return const S(false);
    }
  }

  static S read(BuildContext context) {
    try {
      return S(context.read<PreferencesProvider>().isEn);
    } catch (_) {
      return const S(false);
    }
  }

  String t(String id, String enText) => en ? enText : id;

  // --- Auth & Password Recovery ---
  String get appBrandName => 'Smart Wardrobe';
  String get welcomeBack => t('Selamat datang kembali', 'Welcome back');
  String get brandPitch => t(
      'Pantau suhu, kelembapan, dan kesegaran pakaianmu secara real-time dalam satu sentuhan.',
      'Monitor temperature, humidity, and garment freshness in real time with a single touch.');
  String get signInHelper => t(
      'Gunakan email atau username akunmu.',
      'Sign in using your registered email or username.');
  String get createAccount => t('Buat Akun Baru', 'Create Account');
  String get startMonitoring =>
      t('Mulai pantau lemari pintarmu hari ini', 'Start monitoring your smart wardrobe today');
  String get signIn => t('Masuk', 'Sign In');
  String get signUp => t('Daftar', 'Sign Up');
  String get signedInSuccess => t('Berhasil masuk', 'Signed in');
  String get humanAuthErrorPrefix => t(
      'Kata sandi atau akun belum cocok. Coba periksa lagi atau ',
      'Password or account did not match. Double-check or ');
  String get resetViaEmailLink => t('reset lewat email.', 'reset via email.');
  String quickSignInAs(String name) =>
      t('Masuk cepat sebagai $name', 'Quick sign-in as $name');
  String get quickDemoSignIn =>
      t('Masuk cepat akun demo (@samsii)', '1-Tap Demo Sign-In (@samsii)');
  String get orShortcutLabel => t('atau jalan pintas', 'or quick shortcut');
  String get forgetSavedTooltip =>
      t('Hapus akun tersimpan', 'Forget saved account');
  String get emailOrUsername =>
      t('Email / Nama pengguna', 'Email / Username');
  String get fullName => t('Nama lengkap', 'Full name');
  String get username => t('Nama pengguna', 'Username');
  String get email => 'Email';
  String get password => t('Kata sandi', 'Password');
  String get confirmPassword =>
      t('Konfirmasi kata sandi', 'Confirm password');
  String get rememberMe => t('Ingat saya', 'Remember me');
  String get forgotPasswordQ => t('Lupa kata sandi?', 'Forgot password?');
  String get orContinueWith =>
      t('atau lanjutkan dengan', 'or continue with');
  String get noAccountYet =>
      t('Belum punya akun? ', "Don't have an account? ");
  String get alreadyHaveAccount =>
      t('Sudah punya akun? ', 'Already have an account? ');
  String get secureConnection =>
      t('Koneksi aman • v1.0.0', 'Secure connection • v1.0.0');
  String get use8Chars =>
      t('Gunakan 8+ karakter, angka, & simbol', 'Use 8+ characters, numbers & symbols');
  String get scrollHint => t('Gulir', 'Scroll');
  String get agreePrefix => t('Saya menyetujui ', 'I agree to the ');
  String get termsOfService => t('Ketentuan Layanan', 'Terms of Service');
  String get andWord => t(' dan ', ' and ');
  String get privacyPolicy => t('Kebijakan Privasi', 'Privacy Policy');
  String get passwordMismatch =>
      t('Konfirmasi kata sandi tidak cocok', 'Passwords do not match');

  // --- Forgot Password Flow ---
  String get forgotTitle => t('Lupa kata sandi?', 'Forgot password?');
  String get forgotSubtitle => t(
      'Masukkan email akun Anda. Kami akan mengirim kode reset 6 digit.',
      'Enter your account email. We will send a 6-digit reset code.');
  String get sendResetCode => t('Kirim kode reset', 'Send reset code');
  String get rememberIt => t('Sudah ingat? ', 'Remembered it? ');
  String get checkEmailTitle => t('Periksa email Anda', 'Check your email');
  String checkEmailSubtitle(String mail) => t(
      'Kode 6 digit dikirim ke $mail. Masukkan di bawah untuk melanjutkan.',
      'A 6-digit code was sent to $mail. Enter it below to continue.');
  String get verifyCode => t('Verifikasi kode', 'Verify code');
  String resendIn(String mmss) => t(
      'Belum terima? Kirim ulang dalam $mmss',
      "Didn't receive it? Resend in $mmss");
  String get resendNow => t('Belum terima? Kirim ulang kode', 'Resend code now');
  String get wrongEmail => t('Email salah? ', 'Wrong email? ');
  String get changeEmail => t('Ubah email', 'Change email');
  String get newPasswordTitle =>
      t('Buat kata sandi baru', 'Create new password');
  String get newPasswordSubtitle => t(
      'Gunakan kata sandi baru yang berbeda dari sebelumnya.',
      'Use a strong new password different from your previous one.');
  String get newPasswordLabel => t('Kata sandi baru', 'New password');
  String get resetPasswordBtn => t('Reset kata sandi', 'Reset password');
  String get passwordUpdatedTitle =>
      t('Kata sandi diperbarui', 'Password updated');
  String get passwordUpdatedSubtitle => t(
      'Kata sandi berhasil diubah. Masuk dengan kata sandi baru untuk melanjutkan.',
      'Your password has been updated. Sign in with your new password to continue.');
  String get backToSignIn => t('Kembali ke Masuk', 'Back to Sign In');

  // --- Bottom Nav ---
  String get navDashboard => t('Dasbor', 'Dashboard');
  String get navHistory => t('Riwayat', 'History');
  String get navSettings => t('Pengaturan', 'Settings');
  String get nav3d => t('Tampilan 3D', '3D View');
  String get navProfile => t('Profil', 'Profile');

  // --- Dashboard ---
  String greeting(int hour) {
    if (hour < 11) return t('Selamat pagi', 'Good morning');
    if (hour < 15) return t('Selamat siang', 'Good afternoon');
    if (hour < 18) return t('Selamat sore', 'Good evening');
    return t('Selamat malam', 'Good evening');
  }

  String get wardrobeTitle => 'My Smart Wardrobe';
  String liveConnected(bool mqtt) => mqtt
      ? t('Langsung • MQTT Terhubung', 'Live • MQTT Connected')
      : t('Langsung • Server Terhubung', 'Live • Server Connected');
  String get disconnected => t('Terputus', 'Disconnected');
  String updatedAgo(int secs) => secs < 5
      ? t('Diperbarui baru saja', 'Updated just now')
      : t('Diperbarui $secs dtk lalu', 'Updated ${secs}s ago');
  String get sensorReadings => t('Pembacaan Sensor', 'Sensor Readings');
  String get temperature => t('Suhu', 'Temperature');
  String get humidity => t('Kelembapan', 'Humidity');
  String get airQuality => t('Kualitas Udara', 'Air Quality');
  String get mq135Title => t('Gas & Kualitas Udara', 'Gas & Air Quality');
  String get mq135Compounds => t(
      'Pembacaan Analog Langsung (ADC 0–4095) · NH₃ · CO₂',
      'Direct Analog Reading (ADC 0–4095) · NH₃ · CO₂');
  String get envOptimal =>
      t('Lingkungan Lemari Optimal', 'Cabinet Environment Optimal');
  String envWarning(int count) => t(
      '$count Sensor Melewati Batas Aman',
      '$count Sensor(s) Above Safe Threshold');
  String get envWaiting =>
      t('Menunggu telemetri sensor...', 'Waiting for sensor telemetry...');
  String get streamLive => t('Langsung', 'Live');
  String get streamPaused => t('Dijeda', 'Paused');
  String get pauseStream => t('Jeda pembaruan langsung', 'Pause live stream');
  String get resumeStream =>
      t('Lanjutkan pembaruan langsung', 'Resume live stream');
  String limitLabel(String v) => t('Batas ≤ $v', 'Limit ≤ $v');
  String get zoneClean => t('Bersih', 'Clean');
  String get zoneModerate => t('Sedang', 'Moderate');
  String get zoneHazard => t('Bahaya', 'High Gas');
  String get cleanAir => t('Bersih', 'Clean');
  String get inRange => t('Optimal', 'Optimal');
  String get moderate => t('Waspada', 'Moderate');
  String get highAlert => t('Melewati Batas', 'Above Limit');
  String get poorAir => t('Gas Tinggi', 'High Gas');
  String get sessionAvg => t('Rata-rata sesi', 'Session avg');
  String get sessionPeak => t('Puncak sesi', 'Session peak');
  String get linkedActuator => t('Aktuator terkait', 'Linked actuator');
  String get openFullHistory =>
      t('Buka Grafik Riwayat', 'Open History Chart');
  String get editThresholdBtn =>
      t('Atur Ambang Batas', 'Configure Threshold');
  String get standbyState => t('Siaga', 'Standby');
  String get quickControls => t('Kontrol Cepat', 'Quick Controls');
  String get manualMode => t('Mode Manual', 'Manual Mode');
  String get autoMode => t('Mode Otomatis', 'Auto Mode');
  String get lampName => t('Lampu Pijar', 'Incandescent Lamp');
  String get peltierName => t('Pendingin Peltier', 'Peltier Cooler');
  String get fanName => t('Kipas Pembuangan', 'Exhaust Fan');
  String get buzzerName => t('Alarm Buzzer', 'Buzzer Alarm');
  String get activeState => t('Aktif', 'Active');
  String get coolingState => t('Mendinginkan', 'Cooling');
  String get ventilatingState => t('Menyedot udara', 'Ventilating');
  String get soundingState => t('Berbunyi', 'Sounding');
  String get offState => t('Mati', 'Off');
  String get onUpper => t('NYALA', 'ON');
  String get offUpper => t('MATI', 'OFF');

  // --- History & Analytics ---
  String get historyTitle => t('Riwayat & Analitik', 'History & Analytics');
  String get historySubtitle =>
      t('Data sensor terolah', 'Processed sensor logs');
  String get periodDaily => t('Harian', 'Daily');
  String get periodWeekly => t('Mingguan', 'Weekly');
  String get periodMonthly => t('Bulanan', 'Monthly');
  String get tempTrend => t('Tren suhu', 'Temperature trend');
  String get humTrend => t('Tren kelembapan', 'Humidity trend');
  String get airTrend => t('Tren nilai ADC gas', 'Gas ADC trend');
  String get avgLabel => t('Rata-rata', 'Average');
  String get maxLabel => t('Maks', 'Max');
  String get minLabel => t('Min', 'Min');
  String get peakLabel => t('Puncak', 'Peak');
  String get alertsLabel => t('Peringatan', 'Alerts');
  String comparedSummary(int alerts) => t(
      'Dibanding periode lalu • $alerts peringatan',
      'Compared to last period • $alerts alerts');
  String get exportCsv => t('Ekspor ke CSV', 'Export to CSV');

  // --- Settings ---
  String get settingsSubtitle =>
      t('Atur ambang otomatisasi', 'Configure automation thresholds');
  String get tempRule => t('Aturan Suhu', 'Temperature Rule');
  String tempRuleDesc(int v) => t(
      'Nyalakan pendingin Peltier jika suhu > $v°C',
      'Turn on Peltier cooler if temperature > $v°C');
  String get humRule => t('Aturan Kelembapan', 'Humidity Rule');
  String humRuleDesc(int v) => t(
      'Nyalakan kipas jika kelembapan > $v%',
      'Turn on exhaust fan if humidity > $v%');
  String get airRule => t('Aturan Sensor Gas (ADC)', 'Gas Sensor Rule (ADC)');
  String airRuleDesc(int v) => t(
      'Aktifkan peringatan jika pembacaan analog > $v ADC',
      'Trigger alert if raw analog reading > $v ADC');
  String get notifications => t('Notifikasi', 'Notifications');
  String get pushNotif => t('Notifikasi push', 'Push notifications');
  String get soundAlert => t('Peringatan suara', 'Sound alerts');
  String get scrollForNotif =>
      t('Gulir untuk notifikasi', 'Scroll for notifications');
  String get saveConfig => t('Simpan Konfigurasi', 'Save Configuration');
  String get resetDefault => t('Kembalikan ke Default', 'Reset to Default');

  // --- 3D View ---
  String get view3dSubtitle =>
      t('Geser untuk putar • Cubit untuk zoom', 'Drag to rotate • Pinch to zoom');
  String get cabinet01 => t('LEMARI 01', 'CABINET 01');
  String get synced => t('Tersinkron', 'Synced');
  String get view360 => t('Tampilan lemari 360°', '360° cabinet view');
  String get interiorHeatmap =>
      t('Peta panas interior', 'Interior thermal map');
  String get cool18 => t('Sejuk · 18°C', 'Cool · 18°C');
  String get hot40 => t('40°C · Panas', '40°C · Hot');

  // --- Profile, Preferences, Language & Subscription ---
  String get proMember => t('Anggota Pro', 'Pro Member');
  String get freeMember => t('Akun Gratis', 'Free Plan');
  String get editProfile => t('Edit Profil', 'Edit Profile');
  String get mySubscription => t('Langganan Saya', 'My Subscription');
  String get activeBadge => t('Aktif', 'Active');
  String get monthsWord => t('bulan', 'months');
  String get subDuration => t('Durasi langganan', 'Subscription duration');
  String get startedLabel => t('Dimulai', 'Started');
  String get renewsLabel => t('Diperpanjang', 'Renews');
  String get nextPayment => t('Pembayaran berikutnya', 'Next payment');
  String get upgradePlan => t('Tingkatkan Paket', 'Upgrade Plan');
  String get manage => t('Kelola', 'Manage');
  String get subscriptionType => t('Jenis Langganan', 'Subscription Type');
  String get individual => t('Individu', 'Individual');
  String get oneUser => t('1 pengguna', '1 user');
  String get family => t('Keluarga', 'Family');
  String get upTo6 => t('Hingga 6 anggota', 'Up to 6 members');
  String get preferences => t('Preferensi', 'Preferences');
  String get language => t('Bahasa', 'Language');
  String get chooseAppLanguage =>
      t('Pilih bahasa aplikasi', 'Choose application language');
  String get activeLanguage => t('Bahasa aktif', 'Active language');
  String get englishSubtitle => t('Bahasa Inggris', 'English language');
  String get indonesianSubtitle =>
      t('Bahasa Indonesia', 'Indonesian language');
  String get appearance => t('Tampilan', 'Appearance');
  String get dark => t('Gelap', 'Dark');
  String get light => t('Terang', 'Light');
  String get auto => t('Otomatis', 'Auto');
  String get paymentMethods => t('Metode Pembayaran', 'Payment Methods');
  String get paymentHistory => t('Riwayat Pembayaran', 'Billing History');
  String get helpSupport => t('Bantuan & Dukungan', 'Help & Support');
  String get signOut => t('Keluar', 'Sign Out');
  String get cancel => t('Batal', 'Cancel');
  String get proFeatureTitle => t('Fitur Pro', 'Pro Feature');
}
