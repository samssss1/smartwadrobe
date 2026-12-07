import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../providers/auth_provider.dart';
import '../services/biometric_auth_service.dart';
import '../widgets/app_toast.dart';
import '../widgets/avatar.dart';
import '../widgets/connection_dialog.dart';
import '../widgets/language_sheet.dart';
import '../widgets/smart_wardrobe_logo.dart';
import 'forgot_password_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _login = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  final _loginFocus = FocusNode();
  final _passwordFocus = FocusNode();

  late final AnimationController _shakeCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 400),
  );

  bool _isSignUp = false;
  bool _hidePass = true;
  bool _hideConfirm = true;
  bool _agree = false;
  bool _remember = true;
  bool _loginSucceeded = false;
  BiometricKind _biometricKind = BiometricKind.fingerprint;

  List<TextEditingController> get _all =>
      [_name, _username, _email, _login, _password, _confirmPassword];

  @override
  void initState() {
    super.initState();
    for (final c in _all) {
      c.addListener(_refresh);
    }
    _refreshBiometricKind();
  }

  Future<void> _refreshBiometricKind() async {
    final detected = await BiometricAuthService.detectKind();
    if (mounted && detected != _biometricKind) {
      setState(() => _biometricKind = detected);
    }
  }

  @override
  void dispose() {
    _shakeCtrl.dispose();
    _loginFocus.dispose();
    _passwordFocus.dispose();
    for (final c in _all) {
      c.dispose();
    }
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  String _resolvedUsername() {
    final raw = _username.text.trim();
    if (raw.length >= 3) return raw;
    final fromMail = _email.text
        .trim()
        .split('@')
        .first
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
    if (fromMail.length >= 3) return fromMail;
    final fromName = _name.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    return fromName.length >= 3
        ? fromName
        : 'user_${DateTime.now().millisecondsSinceEpoch % 10000}';
  }

  bool get _valid {
    if (_isSignUp) {
      final unameOk = _username.text.trim().isEmpty ||
          Validators.username(_username.text) == null;
      return Validators.required(_name.text, 'Nama') == null &&
          unameOk &&
          Validators.email(_email.text) == null &&
          Validators.password(_password.text) == null &&
          _confirmPassword.text == _password.text &&
          _agree;
    }
    return Validators.required(_login.text, 'Email/username') == null &&
        Validators.required(_password.text, 'Password') == null;
  }

  void _setMode(bool signUp) {
    if (_loginSucceeded) return;
    _password.clear();
    _confirmPassword.clear();
    _formKey.currentState?.reset();
    context.read<AuthProvider>().clearError();
    setState(() {
      _isSignUp = signUp;
      _agree = false;
    });
  }

  void _openForgotPassword() {
    final candidate = _isSignUp ? _email.text.trim() : _login.text.trim();
    final initMail = candidate.contains('@') ? candidate : '';
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ForgotPasswordScreen(initialEmail: initMail),
      ),
    );
  }

  void _triggerTypoRecovery({bool fromQuickLogin = false}) {
    HapticFeedback.lightImpact();
    if (!MediaQuery.disableAnimationsOf(context)) {
      _shakeCtrl.forward(from: 0);
    }
    if (fromQuickLogin) {
      // Kosongkan sandi lama & lepas fokus semu agar saat user menyentuh
      // kolom Kata Sandi, keyboard HP langsung muncul normal tanpa terkunci!
      _password.clear();
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  Future<void> _completeWithGreenCheck(AuthProvider auth) async {
    TextInput.finishAutofillContext();
    HapticFeedback.mediumImpact();
    setState(() => _loginSucceeded = true);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    await Future.delayed(
      Duration(milliseconds: reduceMotion ? 120 : 480),
    );
    if (!mounted) return;
    auth.completePendingLogin();
  }

  Future<void> _submit() async {
    if (_loginSucceeded) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      _triggerTypoRecovery();
      return;
    }
    final auth = context.read<AuthProvider>();
    bool ok;
    if (_isSignUp) {
      ok = await auth.register(
        name: _name.text,
        username: _resolvedUsername(),
        email: _email.text,
        password: _password.text,
        deferGate: true,
      );
    } else {
      ok = await auth.login(
        _login.text,
        _password.text,
        remember: _remember,
        deferGate: true,
      );
    }
    if (!mounted) return;
    if (ok) {
      await _completeWithGreenCheck(auth);
    } else {
      _triggerTypoRecovery();
    }
  }

  Future<void> _handleQuickShortcut(AuthProvider auth) async {
    if (auth.loading || _loginSucceeded) return;
    final s = S.read(context);
    FocusManager.instance.primaryFocus?.unfocus();

    final saved = auth.savedAccount;
    final accountLabel = saved != null
        ? '${saved.name} (@${saved.username})'
        : s.t('Akun Demo (@samsii)', 'Demo Account (@samsii)');

    final verified = await BiometricAuthService.authenticate(
      context,
      accountLabel: accountLabel,
    );
    await _refreshBiometricKind();
    if (!verified || !mounted) return;

    bool ok;
    if (saved != null) {
      _login.text = saved.loginKey;
      ok = await auth.quickLogin(deferGate: true);
    } else {
      _login.text = 'samsii';
      ok = await auth.login(
        'samsii',
        'password123',
        remember: true,
        deferGate: true,
      );
    }
    if (!mounted) return;
    if (ok) {
      await _completeWithGreenCheck(auth);
    } else {
      if (saved != null) {
        await auth.forgetSavedAccount();
      }
      if (!mounted) return;
      _triggerTypoRecovery(fromQuickLogin: true);
      AppToast.warning(
        context,
        s.t('Kata Sandi Telah Berubah', 'Password Has Changed'),
        subtitle: s.t(
          'Ketuk kolom Kata Sandi untuk mengetik sandi terbaru',
          'Tap the Password field to enter your updated password',
        ),
      );
    }
  }

  void _done() {
    if (_valid) _submit();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final p = context.palette;
    final s = S.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                children: [
                  // Baris utilitas atas aplikasi mobile: Tema + Bahasa
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ThemeChipButton(),
                      SizedBox(width: 8),
                      LanguageChipButton(),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Momen 1 Mobile: Header Identitas Kompak Smart Wardrobe
                  _MobileBrandHeader(isSignUp: _isSignUp),
                  const SizedBox(height: 14),

                  // Kartu Form Mobile (langsung terlihat penuh tanpa perlu scroll pada mode Masuk)
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: p.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: p.isDark ? 0.24 : 0.05),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: _formCardBody(auth, p, s),
                  ),
                  const SizedBox(height: 14),
                  _footer(p, s),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(100),
                    onTap: () => showConnectionDialog(context),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.dns_outlined,
                            size: 13.5,
                            color: p.muted,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '${s.secureConnection} • ${s.t('Atur IP Server', 'Server IP')}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 11.5, color: p.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _formCardBody(AuthProvider auth, AppPalette p, S s) {
    final confirmMatches = _confirmPassword.text.isNotEmpty &&
        _confirmPassword.text == _password.text;

    return AnimatedBuilder(
      animation: _shakeCtrl,
      builder: (context, child) {
        final t = _shakeCtrl.value;
        final dx = math.sin(t * math.pi * 4) * (1.0 - t) * 9.0;
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _tabs(p, s),
              const SizedBox(height: 16),

              if (_isSignUp) ...[
                _field(
                  p: p,
                  label: s.fullName,
                  controller: _name,
                  hint: 'Badrus Samsi',
                  icon: Icons.person_outline_rounded,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) => Validators.required(v, s.fullName),
                ),
                _field(
                  p: p,
                  label: s.username,
                  controller: _username,
                  hint: 'samsii',
                  icon: Icons.alternate_email_rounded,
                  autofillHints: const [AutofillHints.newUsername],
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? null
                      : Validators.username(v),
                ),
                _field(
                  p: p,
                  label: s.email,
                  controller: _email,
                  hint: 'nama@email.com',
                  icon: Icons.mail_outline_rounded,
                  type: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                ),
              ] else
                _field(
                  p: p,
                  label: s.emailOrUsername,
                  controller: _login,
                  focusNode: _loginFocus,
                  hint: 'samsii / nama@email.com',
                  icon: Icons.mail_outline_rounded,
                  type: TextInputType.emailAddress,
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.email,
                  ],
                  onChanged: (_) {
                    if (auth.error != null) auth.clearError();
                  },
                  validator: (v) => Validators.required(v, s.emailOrUsername),
                ),

              _field(
                p: p,
                label: s.password,
                controller: _password,
                focusNode: _passwordFocus,
                hint: '••••••••',
                icon: Icons.lock_outline_rounded,
                password: true,
                hide: _hidePass,
                autofillHints: [
                  _isSignUp
                      ? AutofillHints.newPassword
                      : AutofillHints.password,
                ],
                onChanged: (_) {
                  if (auth.error != null) auth.clearError();
                },
                onToggleHide: () => setState(() => _hidePass = !_hidePass),
                validator: _isSignUp
                    ? Validators.password
                    : (v) => Validators.required(v, s.password),
                action:
                    _isSignUp ? TextInputAction.next : TextInputAction.done,
                onDone: _isSignUp ? null : _done,
              ),

              if (_isSignUp) ...[
                _strength(p, s),
                const SizedBox(height: 6),
                _field(
                  p: p,
                  label: s.confirmPassword,
                  controller: _confirmPassword,
                  hint: '••••••••',
                  icon: Icons.lock_outline_rounded,
                  password: true,
                  hide: _hideConfirm,
                  autofillHints: const [AutofillHints.newPassword],
                  onToggleHide: () =>
                      setState(() => _hideConfirm = !_hideConfirm),
                  trailingOverride: confirmMatches
                      ? Icon(Icons.check_circle_rounded,
                          color: p.green, size: 20)
                      : null,
                  validator: (v) {
                    if (v == null || v.isEmpty) {
                      return Validators.required(v, s.confirmPassword);
                    }
                    return v == _password.text ? null : s.passwordMismatch;
                  },
                  action: TextInputAction.done,
                  onDone: _done,
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 2, bottom: 14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _agree = !_agree),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            margin: const EdgeInsets.only(top: 2),
                            decoration: BoxDecoration(
                              color: _agree ? p.cyan : p.inputBg,
                              borderRadius: BorderRadius.circular(5),
                              border: Border.all(
                                color: _agree ? p.cyan : p.border,
                              ),
                            ),
                            child: _agree
                                ? Icon(Icons.check_rounded,
                                    size: 13, color: p.onCyan)
                                : null,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.45,
                                  color: p.muted,
                                ),
                                children: [
                                  TextSpan(text: s.agreePrefix),
                                  TextSpan(
                                    text: s.termsOfService,
                                    style: TextStyle(color: p.accentText),
                                  ),
                                  TextSpan(text: s.andWord),
                                  TextSpan(
                                    text: s.privacyPolicy,
                                    style: TextStyle(color: p.accentText),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ] else
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => setState(() => _remember = !_remember),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 4,
                              horizontal: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: _remember ? p.cyan : p.inputBg,
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: _remember ? p.cyan : p.border,
                                    ),
                                  ),
                                  child: _remember
                                      ? Icon(Icons.check_rounded,
                                          size: 12, color: p.onCyan)
                                      : null,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    s.rememberMe,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        TextStyle(fontSize: 12, color: p.muted),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          minimumSize: const Size(44, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _openForgotPassword,
                        child: Text(
                          s.forgotPasswordQ,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.accentText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Momen 3: Pesan Error Manusiawi di atas tombol (tidak tertutup keyboard HP)
              if (auth.error != null)
                _HumanFriendlyErrorBox(
                  rawError: auth.error!,
                  isSignUp: _isSignUp,
                  onResetTap: _openForgotPassword,
                ),

              // Momen 4: Tombol Masuk berubah dari Loading -> Centang Hijau ✓
              _MorphSubmitButton(
                label: _isSignUp ? s.signUp : s.signIn,
                successLabel: s.signedInSuccess,
                loading: auth.loading,
                succeeded: _loginSucceeded,
                onPressed: _valid ? _submit : null,
              ),

              // Momen 2 (Mobile Shortcut): 1 Jalan Pintas Masuk Cepat 1-Sentuhan
              if (!_isSignUp) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: Divider(color: p.border, height: 1)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        s.orShortcutLabel,
                        style: TextStyle(fontSize: 11.5, color: p.muted),
                      ),
                    ),
                    Expanded(child: Divider(color: p.border, height: 1)),
                  ],
                ),
                const SizedBox(height: 12),
                _OneTapQuickShortcut(
                  savedAccount: auth.savedAccount,
                  biometricKind: _biometricKind,
                  busy: auth.loading || _loginSucceeded,
                  onQuickTap: () => _handleQuickShortcut(auth),
                  onForget: auth.savedAccount != null
                      ? auth.forgetSavedAccount
                      : null,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabs(AppPalette p, S s) {
    Widget tab(String label, bool selected, VoidCallback onTap) => Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 32,
              decoration: BoxDecoration(
                color: selected ? p.cyan : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? p.onCyan : p.muted,
                ),
              ),
            ),
          ),
        );

    return Container(
      height: 40,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.inputBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          tab(s.signIn, !_isSignUp, () => _setMode(false)),
          tab(s.signUp, _isSignUp, () => _setMode(true)),
        ],
      ),
    );
  }

  Widget _field({
    required AppPalette p,
    required String label,
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required String? Function(String?) validator,
    FocusNode? focusNode,
    Iterable<String>? autofillHints,
    ValueChanged<String>? onChanged,
    TextInputType? type,
    bool password = false,
    bool hide = true,
    VoidCallback? onToggleHide,
    Widget? trailingOverride,
    TextInputAction action = TextInputAction.next,
    VoidCallback? onDone,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
          const SizedBox(height: 5),
          TextFormField(
            key: ValueKey(controller),
            controller: controller,
            focusNode: focusNode,
            obscureText: password && hide,
            keyboardType: type,
            autofillHints: autofillHints,
            textInputAction: action,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validator,
            onTap: () {
              focusNode?.requestFocus();
              SystemChannels.textInput.invokeMethod<void>('TextInput.show');
            },
            onChanged: onChanged,
            onFieldSubmitted: (_) => onDone?.call(),
            style: TextStyle(fontSize: 13.5, color: p.text),
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: Icon(icon, size: 19),
              suffixIcon: trailingOverride ??
                  (password
                      ? IconButton(
                          tooltip:
                              hide ? 'Tampilkan sandi' : 'Sembunyikan sandi',
                          icon: Icon(
                            hide
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 19,
                          ),
                          onPressed: onToggleHide,
                        )
                      : null),
            ),
          ),
        ],
      ),
    );
  }

  Widget _strength(AppPalette p, S s) {
    final score = Validators.passwordStrength(_password.text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(
              4,
              (i) => Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: i < 3 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: i < score ? p.green : p.track,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            s.use8Chars,
            style: TextStyle(fontSize: 11.5, color: p.muted),
          ),
        ],
      ),
    );
  }

  Widget _footer(AppPalette p, S s) {
    return GestureDetector(
      onTap: () => _setMode(!_isSignUp),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 14, color: p.muted),
            children: [
              TextSpan(
                  text: _isSignUp ? s.alreadyHaveAccount : s.noAccountYet),
              TextSpan(
                text: _isSignUp ? s.signIn : s.signUp,
                style: TextStyle(
                  color: p.accentText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Header Kompak Mobile: Identitas Smart Wardrobe & Sapaan Hangat tanpa memakan ruang layar HP.
class _MobileBrandHeader extends StatelessWidget {
  final bool isSignUp;
  const _MobileBrandHeader({required this.isSignUp});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.isDark
              ? [const Color(0xFF13203B), const Color(0xFF0E1628)]
              : [const Color(0xFFE0F7FA), const Color(0xFFF0FDF4)],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
      ),
      child: Row(
        children: [
          const SmartWardrobeLogo(size: 52, showGlow: true),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.appBrandName,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    color: p.accentText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isSignUp ? s.createAccount : s.welcomeBack,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: p.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isSignUp ? s.startMonitoring : s.signInHelper,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: p.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HumanFriendlyErrorBox extends StatelessWidget {
  final String rawError;
  final bool isSignUp;
  final VoidCallback onResetTap;

  const _HumanFriendlyErrorBox({
    required this.rawError,
    required this.isSignUp,
    required this.onResetTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);
    final isCredentialMismatch = !isSignUp &&
        (rawError.toLowerCase().contains('salah') ||
            rawError.toLowerCase().contains('credentials') ||
            rawError.toLowerCase().contains('password'));

    final textColor =
        p.isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.danger.withValues(alpha: p.isDark ? 0.12 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.info_outline_rounded,
              size: 17,
              color: textColor,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: isCredentialMismatch
                ? Text.rich(
                    TextSpan(
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: textColor,
                      ),
                      children: [
                        TextSpan(text: s.humanAuthErrorPrefix),
                        TextSpan(
                          text: s.resetViaEmailLink,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = onResetTap,
                        ),
                      ],
                    ),
                  )
                : Text(
                    rawError,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: textColor,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _MorphSubmitButton extends StatelessWidget {
  final String label;
  final String successLabel;
  final bool loading;
  final bool succeeded;
  final VoidCallback? onPressed;

  const _MorphSubmitButton({
    required this.label,
    required this.successLabel,
    required this.loading,
    required this.succeeded,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final enabled = onPressed != null && !loading && !succeeded;

    final bgColor = succeeded
        ? const Color(0xFF10B981)
        : ((enabled || loading) ? p.cyan : p.cyan.withValues(alpha: 0.38));

    final fgColor = succeeded ? Colors.white : p.onCyan;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: (enabled || succeeded)
            ? [
                BoxShadow(
                  color: (succeeded ? const Color(0xFF10B981) : p.cyan)
                      .withValues(alpha: 0.28),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(14),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: succeeded
                  ? Row(
                      key: const ValueKey('ok'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 21,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          successLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    )
                  : loading
                      ? SizedBox(
                          key: const ValueKey('spin'),
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: fgColor,
                          ),
                        )
                      : Text(
                          label,
                          key: ValueKey(label),
                          style: TextStyle(
                            color: fgColor,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OneTapQuickShortcut extends StatelessWidget {
  final SavedQuickAccount? savedAccount;
  final BiometricKind biometricKind;
  final bool busy;
  final VoidCallback onQuickTap;
  final VoidCallback? onForget;

  const _OneTapQuickShortcut({
    required this.savedAccount,
    required this.biometricKind,
    required this.busy,
    required this.onQuickTap,
    this.onForget,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);
    final acc = savedAccount;
    final isFaceId = biometricKind == BiometricKind.faceId;
    final bioBadgeLabel = isFaceId
        ? 'Face ID'
        : s.t('Sidik Jari', 'Fingerprint');

    return Material(
      color: p.inputBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.border),
      ),
      child: InkWell(
        onTap: busy ? null : onQuickTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                if (acc != null)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Avatar(
                        name: acc.name,
                        url: acc.avatarUrl,
                        size: 34,
                        radius: 17,
                      ),
                      Positioned(
                        right: -3,
                        bottom: -3,
                        child: Container(
                          width: 17,
                          height: 17,
                          decoration: BoxDecoration(
                            color: p.card,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.border),
                          ),
                          child: Center(
                            child: isFaceId
                                ? _MiniFaceIdIcon(
                                    size: 10,
                                    color: p.accentText,
                                  )
                                : Icon(
                                    Icons.fingerprint_rounded,
                                    size: 11.5,
                                    color: p.accentText,
                                  ),
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: p.cyan.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: isFaceId
                          ? _MiniFaceIdIcon(size: 18, color: p.accentText)
                          : Icon(
                              Icons.fingerprint_rounded,
                              size: 20,
                              color: p.accentText,
                            ),
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        acc != null
                            ? s.quickSignInAs(acc.name.split(' ').first)
                            : s.quickDemoSignIn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.text,
                        ),
                      ),
                      Text(
                        acc != null
                            ? '@${acc.username} • $bioBadgeLabel'
                            : s.t(
                                'Verifikasi cepat dengan $bioBadgeLabel',
                                'Quick verify with $bioBadgeLabel',
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: p.muted),
                      ),
                    ],
                  ),
                ),
                if (acc != null && onForget != null)
                  IconButton(
                    onPressed: busy ? null : onForget,
                    tooltip: s.forgetSavedTooltip,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, size: 17, color: p.muted),
                  )
                else
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: p.cyan.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      bioBadgeLabel,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: p.accentText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ikon mini Face ID ala iOS untuk lencana tombol Masuk Cepat.
class _MiniFaceIdIcon extends StatelessWidget {
  final double size;
  final Color color;

  const _MiniFaceIdIcon({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _MiniFaceIdPainter(color)),
    );
  }
}

class _MiniFaceIdPainter extends CustomPainter {
  final Color color;
  const _MiniFaceIdPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = (w * 0.105).clamp(1.1, 2.0);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final arm = w * 0.28;
    final r = w * 0.18;
    final p = stroke / 2;

    final path = Path()
      ..moveTo(p, p + arm)
      ..lineTo(p, p + r)
      ..arcToPoint(Offset(p + r, p), radius: Radius.circular(r))
      ..lineTo(p + arm, p)
      ..moveTo(w - p - arm, p)
      ..lineTo(w - p - r, p)
      ..arcToPoint(Offset(w - p, p + r), radius: Radius.circular(r))
      ..lineTo(w - p, p + arm)
      ..moveTo(w - p, h - p - arm)
      ..lineTo(w - p, h - p - r)
      ..arcToPoint(Offset(w - p - r, h - p), radius: Radius.circular(r))
      ..lineTo(w - p - arm, h - p)
      ..moveTo(p + arm, h - p)
      ..lineTo(p + r, h - p)
      ..arcToPoint(Offset(p, h - p - r), radius: Radius.circular(r))
      ..lineTo(p, h - p - arm);
    canvas.drawPath(path, paint);

    canvas.drawLine(Offset(w * 0.36, h * 0.36), Offset(w * 0.36, h * 0.45), paint);
    canvas.drawLine(Offset(w * 0.64, h * 0.36), Offset(w * 0.64, h * 0.45), paint);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(w * 0.50, h * 0.60),
        width: w * 0.34,
        height: h * 0.20,
      ),
      0.15 * math.pi,
      0.70 * math.pi,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniFaceIdPainter oldDelegate) =>
      oldDelegate.color != color;
}
