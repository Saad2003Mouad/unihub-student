import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../data/auth_repository.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _repo = AuthRepository();
  final _emailCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _codeSent = false;
  bool _loading = false;
  String? _statusMsg;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _tokenCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendResetEmail() async {
    if (_emailCtrl.text.trim().isEmpty) {
      setState(() => _error = 'يرجى إدخال البريد الإلكتروني الجامعي.');
      return;
    }
    setState(() { _loading = true; _error = null; _statusMsg = null; });
    try {
      final msg = await _repo.forgotPassword(email: _emailCtrl.text);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _statusMsg = msg ?? 'تم إرسال رمز إعادة التعيين إلى بريدك الإلكتروني.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmReset() async {
    if (_tokenCtrl.text.trim().isEmpty || _passCtrl.text.length < 8) {
      setState(() => _error = 'أدخل الرمز المرسل وكلمة مرور من 8 أحرف فأكثر.');
      return;
    }
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'كلمتا المرور غير متطابقتين.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await _repo.resetPassword(
        email: _emailCtrl.text,
        token: _tokenCtrl.text,
        password: _passCtrl.text,
        passwordConfirmation: _confirmCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تم استعادة كلمة المرور بنجاح، يمكنك الدخول الآن.'),
        backgroundColor: AppColors.secondary,
      ));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('استعادة كلمة المرور')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header illustration
            Center(
              child: Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryLight],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 20),
                  ],
                ),
                child: const Icon(Icons.lock_reset_rounded, color: Colors.white, size: 38),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _codeSent ? 'أدخل رمز التحقق' : 'استعادة كلمة المرور',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _codeSent
                  ? 'أدخل الرمز المرسل لبريدك الإلكتروني وكلمة المرور الجديدة.'
                  : 'أدخل بريدك الجامعي وسنرسل لك رمز إعادة تعيين كلمة المرور.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 28),

            // Alerts
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error))),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_statusMsg != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline_rounded, color: AppColors.secondary, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_statusMsg!, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.secondary))),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Email field
            Text('البريد الإلكتروني المسجل', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              enabled: !_codeSent,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration: InputDecoration(
                hintText: 'student@university.edu',
                prefixIcon: const Icon(Icons.email_outlined),
                filled: _codeSent,
                fillColor: isDark ? Colors.white.withValues(alpha: 0.04) : Colors.black.withValues(alpha: 0.03),
              ),
            ),

            // Code + new password fields (shown after email sent)
            if (_codeSent) ...[
              const SizedBox(height: 18),
              Text('رمز التحقق (Token)', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TextField(
                controller: _tokenCtrl,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  hintText: 'الصق الرمز المرسل لبريدك',
                  prefixIcon: Icon(Icons.key_outlined),
                ),
              ),
              const SizedBox(height: 18),
              Text('كلمة المرور الجديدة', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TextField(
                controller: _passCtrl,
                obscureText: _obscurePass,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  hintText: '8 أحرف فأكثر',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscurePass = !_obscurePass),
                    icon: Icon(_obscurePass ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text('تأكيد كلمة المرور', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TextField(
                controller: _confirmCtrl,
                obscureText: _obscureConfirm,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  hintText: 'تأكيد كلمة المرور',
                  prefixIcon: const Icon(Icons.lock_reset_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                    icon: Icon(_obscureConfirm ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _loading ? null : (_codeSent ? _confirmReset : _sendResetEmail),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 54)),
              child: _loading
                  ? const SizedBox(width: 24, height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                  : Text(
                      _codeSent ? 'تغيير كلمة المرور الآن' : 'إرسال تعليمات الاستعادة',
                      style: const TextStyle(fontSize: 16),
                    ),
            ),

            if (_codeSent) ...[
              const SizedBox(height: 14),
              TextButton.icon(
                onPressed: _loading ? null : () => setState(() { _codeSent = false; _statusMsg = null; _error = null; }),
                icon: const Icon(Icons.arrow_back_rounded, size: 16),
                label: const Text('تعديل البريد الإلكتروني'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
