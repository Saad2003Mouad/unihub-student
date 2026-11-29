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
    setState(() {
      _loading = true;
      _error = null;
      _statusMsg = null;
    });
    try {
      final msg = await _repo.forgotPassword(email: _emailCtrl.text);
      if (!mounted) return;
      setState(() {
        _codeSent = true;
        _statusMsg =
            msg ?? 'تم إرسال رمز إعادة التعيين إلى بريدك الإلكتروني.';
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
      setState(
          () => _error = 'أدخل الرمز المرسل وكلمة مرور من 8 أحرف فأكثر.');
      return;
    }
    if (_passCtrl.text != _confirmCtrl.text) {
      setState(() => _error = 'كلمتا المرور غير متطابقتين.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _repo.resetPassword(
        email: _emailCtrl.text,
        token: _tokenCtrl.text,
        password: _passCtrl.text,
        passwordConfirmation: _confirmCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم استعادة كلمة المرور بنجاح، يمكنك الدخول الآن.'),
          backgroundColor: AppColors.secondary,
        ),
      );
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
    return Scaffold(
      appBar: AppBar(title: const Text('استعادة كلمة المرور')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style:
                      theme.textTheme.bodySmall?.copyWith(color: AppColors.error),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_statusMsg != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _statusMsg!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.secondary),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text('البريد الإلكتروني المسجل', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            TextField(
              controller: _emailCtrl,
              enabled: !_codeSent,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                hintText: 'student@university.edu',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
            if (_codeSent) ...[
              const SizedBox(height: 16),
              Text('رمز التحقق (Token)', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              TextField(
                controller: _tokenCtrl,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  hintText: 'الصق الرمز المرسل لبريدك',
                  prefixIcon: Icon(Icons.key_outlined),
                ),
              ),
              const SizedBox(height: 16),
              Text('كلمة المرور الجديدة', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              TextField(
                controller: _passCtrl,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  hintText: '8 أحرف فأكثر (حروف كبيرة وصغيرة وأرقام)',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 16),
              Text('تأكيد كلمة المرور', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              TextField(
                controller: _confirmCtrl,
                obscureText: true,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  hintText: 'تأكيد كلمة المرور',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
              ),
            ],
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: _loading
                  ? null
                  : (_codeSent ? _confirmReset : _sendResetEmail),
              child: _loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_codeSent
                      ? 'تغيير كلمة المرور الآن'
                      : 'إرسال تعليمات الاستعادة'),
            ),
          ],
        ),
      ),
    );
  }
}
