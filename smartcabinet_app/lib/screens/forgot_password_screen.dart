import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../core/validators.dart';
import '../services/api_service.dart';
import '../widgets/gradient_button.dart';
import '../widgets/language_sheet.dart';

/// Alur 4 layar Lupa Kata Sandi sesuai Figma (layar 17, 18, 19, dan 20).
class ForgotPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _api = ApiService();

  int _step = 0; // 0=Email, 1=Verify Code, 2=New Password, 3=Success
  bool _busy = false;
  String? _error;
  String? _debugCode;

  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);
  final List<TextEditingController> _digits =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _digitFocus = List.generate(6, (_) => FocusNode());

  final _newPass = TextEditingController();
  final _confirmPass = TextEditingController();
  bool _hideNew = true;
  bool _hideConfirm = true;

  Timer? _resendTimer;
  int _secondsLeft = 45;

  @override
  void initState() {
    super.initState();
    _email.addListener(() => setState(() {}));
    _newPass.addListener(() => setState(() {}));
    _confirmPass.addListener(() => setState(() {}));
    for (final c in _digits) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _email.dispose();
    _newPass.dispose();
    _confirmPass.dispose();
    for (final c in _digits) {
      c.dispose();
    }
    for (final f in _digitFocus) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _digits.map((c) => c.text.trim()).join();

  void _startCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsLeft = 45);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  Future<void> _sendCode() async {
    final mailErr = Validators.email(_email.text);
    if (mailErr != null) {
      setState(() => _error = mailErr);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final code = await _api.forgotPassword(_email.text);
      if (!mounted) return;
      for (final d in _digits) {
        d.clear();
      }
      setState(() {
        _debugCode = code;
        _step = 1;
      });
      _startCountdown();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _digitFocus.first.requestFocus();
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyCode() async {
    if (_code.length != 6) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.verifyResetCode(_email.text, _code);
      if (!mounted) return;
      setState(() => _step = 2);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final s = S.read(context);
    if (_newPass.text.length < 8) {
      setState(() => _error = s.use8Chars);
      return;
    }
    if (_newPass.text != _confirmPass.text) {
      setState(() => _error = s.passwordMismatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.resetPassword(
        email: _email.text,
        code: _code,
        password: _newPass.text,
      );
      if (!mounted) return;
      setState(() => _step = 3);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = S.of(context);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                  child: switch (_step) {
                    0 => _buildEmailStep(p, s),
                    1 => _buildVerifyStep(p, s),
                    2 => _buildNewPasswordStep(p, s),
                    _ => _buildSuccessStep(p, s),
                  },
                ),
              ),
            ),
            const Positioned(
              right: 20,
              top: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ThemeChipButton(),
                  SizedBox(width: 8),
                  LanguageChipButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _backBar(AppPalette p, VoidCallback onBack) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onBack,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(Icons.chevron_left_rounded, color: p.text, size: 24),
          ),
        ),
      ),
    );
  }

  Widget _iconBadge(AppPalette p, IconData icon) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: p.cyan.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.cyan.withValues(alpha: 0.35)),
      ),
      child: Icon(icon, color: p.cyan, size: 30),
    );
  }

  Widget _errorBanner(AppPalette p) {
    if (_error == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.danger.withValues(alpha: 0.3)),
      ),
      child: Text(_error!, style: TextStyle(color: p.danger, fontSize: 13)),
    );
  }

  Widget _buildEmailStep(AppPalette p, S s) {
    final valid = Validators.email(_email.text) == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _backBar(p, () => Navigator.pop(context)),
        const SizedBox(height: 28),
        _iconBadge(p, Icons.vpn_key_outlined),
        const SizedBox(height: 14),
        Text(
          s.forgotTitle,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: p.text,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          s.forgotSubtitle,
          style: TextStyle(fontSize: 15.5, height: 1.45, color: p.muted),
        ),
        const SizedBox(height: 28),
        Text(
          s.email,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: p.text,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          style: TextStyle(fontSize: 14, color: p.text),
          decoration: const InputDecoration(
            hintText: 'samsi@example.com',
            prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
          ),
          onSubmitted: (_) {
            if (valid) _sendCode();
          },
        ),
        const SizedBox(height: 20),
        _errorBanner(p),
        GradientButton(
          label: s.sendResetCode,
          loading: _busy,
          onPressed: valid ? _sendCode : null,
        ),
        const Spacer(),
        Center(
          child: TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 15, color: p.muted),
                children: [
                  TextSpan(text: s.rememberIt),
                  TextSpan(
                    text: s.signIn,
                    style: TextStyle(
                      color: p.accentText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyStep(AppPalette p, S s) {
    final mm = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (_secondsLeft % 60).toString().padLeft(2, '0');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _backBar(p, () => setState(() => _step = 0)),
        const SizedBox(height: 28),
        _iconBadge(p, Icons.mark_email_read_outlined),
        const SizedBox(height: 14),
        Text(
          s.checkEmailTitle,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: p.text,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          s.checkEmailSubtitle(_email.text.trim()),
          style: TextStyle(fontSize: 15.5, height: 1.45, color: p.muted),
        ),
        if (_debugCode != null) ...[
          const SizedBox(height: 12),
          InkWell(
            onTap: () {
              for (var i = 0; i < 6 && i < _debugCode!.length; i++) {
                _digits[i].text = _debugCode![i];
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: p.cyan.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.cyan.withValues(alpha: 0.35)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.developer_mode_rounded, size: 16, color: p.accentText),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      s.t(
                        'Kode OTP: $_debugCode (ketuk untuk isi otomatis)',
                        'OTP Code: $_debugCode (tap to auto-fill)',
                      ),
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
          ),
        ],
        const SizedBox(height: 24),
        Row(
          children: List.generate(6, (i) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < 5 ? 10 : 0),
                child: SizedBox(
                  height: 60,
                  child: TextField(
                    controller: _digits[i],
                    focusNode: _digitFocus[i],
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.number,
                    maxLength: 1,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: p.text,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                      filled: true,
                      fillColor: p.inputBg,
                    ),
                    onChanged: (val) {
                      if (val.isNotEmpty && i < 5) {
                        _digitFocus[i + 1].requestFocus();
                      } else if (val.isEmpty && i > 0) {
                        _digitFocus[i - 1].requestFocus();
                      }
                    },
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
        _errorBanner(p),
        GradientButton(
          label: s.verifyCode,
          loading: _busy,
          onPressed: _code.length == 6 ? _verifyCode : null,
        ),
        const SizedBox(height: 18),
        Center(
          child: _secondsLeft > 0
              ? Text(
                  s.resendIn('$mm:$ss'),
                  style: TextStyle(fontSize: 14, color: p.muted),
                )
              : TextButton(
                  onPressed: _busy ? null : _sendCode,
                  child: Text(
                    s.resendNow,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.accentText,
                    ),
                  ),
                ),
        ),
        const Spacer(),
        Center(
          child: TextButton(
            onPressed: () => setState(() {
              _error = null;
              _step = 0;
            }),
            child: Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 15, color: p.muted),
                children: [
                  TextSpan(text: s.wrongEmail),
                  TextSpan(
                    text: s.changeEmail,
                    style: TextStyle(
                      color: p.accentText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNewPasswordStep(AppPalette p, S s) {
    final score = Validators.passwordStrength(_newPass.text);
    final canSubmit = _newPass.text.length >= 8 &&
        _newPass.text == _confirmPass.text &&
        score >= 3;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _backBar(p, () => setState(() => _step = 1)),
          const SizedBox(height: 28),
          _iconBadge(p, Icons.lock_outline_rounded),
          const SizedBox(height: 14),
          Text(
            s.newPasswordTitle,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w600,
              color: p.text,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            s.newPasswordSubtitle,
            style: TextStyle(fontSize: 15.5, height: 1.45, color: p.muted),
          ),
          const SizedBox(height: 28),
          Text(
            s.newPasswordLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: p.text,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _newPass,
            obscureText: _hideNew,
            style: TextStyle(fontSize: 14, color: p.text),
            decoration: InputDecoration(
              hintText: '••••••••••',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _hideNew
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _hideNew = !_hideNew),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            s.confirmPassword,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: p.text,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _confirmPass,
            obscureText: _hideConfirm,
            style: TextStyle(fontSize: 14, color: p.text),
            decoration: InputDecoration(
              hintText: '••••••••••',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              suffixIcon: IconButton(
                icon: Icon(
                  _hideConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _hideConfirm = !_hideConfirm),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: List.generate(4, (i) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                  decoration: BoxDecoration(
                    color: i < score ? p.green : p.track,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Text(
            s.use8Chars,
            style: TextStyle(fontSize: 12, color: p.muted),
          ),
          const SizedBox(height: 24),
          _errorBanner(p),
          GradientButton(
            label: s.resetPasswordBtn,
            loading: _busy,
            onPressed: canSubmit ? _resetPassword : null,
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessStep(AppPalette p, S s) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            color: p.green.withValues(alpha: 0.14),
            shape: BoxShape.circle,
            border: Border.all(color: p.green.withValues(alpha: 0.5), width: 1.5),
          ),
          child: Icon(Icons.check_rounded, size: 46, color: p.green),
        ),
        const SizedBox(height: 24),
        Text(
          s.passwordUpdatedTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w600,
            color: p.text,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          s.passwordUpdatedSubtitle,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, height: 1.5, color: p.muted),
        ),
        const SizedBox(height: 32),
        GradientButton(
          label: s.backToSignIn,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}
