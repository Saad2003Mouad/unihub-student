import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key, this.isForced = true});
  final bool isForced;

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _newPassCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _loading = false;
  String? _error;

  String get _newPass => _newPassCtrl.text;
  String get _confirmPass => _confirmPassCtrl.text;

  bool get _hasMinLength => _newPass.length >= 8;
  bool get _notDefault =>
      _newPass != '12345678' && _newPass != '123456789' && _newPass.isNotEmpty;
  bool get _hasLetterOrDigit =>
      RegExp(r'[A-Za-z]').hasMatch(_newPass) && RegExp(r'\d').hasMatch(_newPass);
  bool get _matchesConfirm =>
      _newPass.isNotEmpty && _newPass == _confirmPass;

  bool get _canSubmit => _hasMinLength && _notDefault && _matchesConfirm && !_loading;

  @override
  void dispose() {
    _newPassCtrl.dispose();
    _confirmPassCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_hasMinLength) {
      setState(() => _error = 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل.');
      return;
    }
    if (!_notDefault) {
      setState(() => _error = 'لا يمكن إعادة استخدام كلمة المرور الافتراضية.');
      return;
    }
    if (!_matchesConfirm) {
      setState(() => _error = 'كلمتا المرور غير متطابقتين.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).completePasswordChange(
            newPassword: _newPass,
            confirmPassword: _confirmPass,
            isForcedFlow: widget.isForced,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('تم تحديث كلمة المرور بنجاح!'),
        backgroundColor: AppColors.secondary,
      ));
      if (!widget.isForced) context.pop();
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
    final authState = ref.watch(authProvider);

    return PopScope(
      canPop: !widget.isForced,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !widget.isForced,
          title: Text(widget.isForced ? 'تعيين كلمة المرور الجديدة' : 'تغيير كلمة المرور'),
          actions: [
            if (widget.isForced)
              IconButton(
                tooltip: 'تسجيل الخروج',
                onPressed: () => ref.read(authProvider.notifier).logout(),
                icon: const Icon(Icons.logout_rounded),
              ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Security warning banner
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [AppColors.warning.withValues(alpha: 0.15), AppColors.primary.withValues(alpha: 0.08)]
                          : [AppColors.warning.withValues(alpha: 0.1), AppColors.primary.withValues(alpha: 0.05)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.shield_rounded, color: AppColors.warning, size: 28),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.isForced ? 'إجراء أمني إلزامي' : 'تحديث كلمة مرور الحساب',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              authState.enforcementMessage ??
                                  'يرجى تعيين كلمة مرور جديدة خاصة بك للوصول إلى البوابة.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Error message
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
                        Expanded(child: Text(_error!,
                            style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // New password field
                Text('كلمة المرور الجديدة', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                TextField(
                  controller: _newPassCtrl,
                  obscureText: _obscure1,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'أدخل كلمة مرور قوية (8 أحرف فأكثر)',
                    prefixIcon: const Icon(Icons.lock_reset_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure1 = !_obscure1),
                      icon: Icon(_obscure1 ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Confirm password field
                Text('تأكيد كلمة المرور', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                TextField(
                  controller: _confirmPassCtrl,
                  obscureText: _obscure2,
                  textDirection: TextDirection.ltr,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'أعد إدخال كلمة المرور',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure2 = !_obscure2),
                      icon: Icon(_obscure2 ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Password requirements
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.04)
                        : Colors.black.withValues(alpha: 0.03),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.07),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.checklist_rounded, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text('متطلبات كلمة المرور',
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _RuleRow('8 أحرف أو أرقام على الأقل', _hasMinLength),
                      _RuleRow('ليست كلمة المرور الافتراضية', _notDefault),
                      _RuleRow('مزج حروف وأرقام (مفضّل)', _hasLetterOrDigit, optional: true),
                      _RuleRow('تطابق كلمة المرور مع التأكيد', _matchesConfirm),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                ElevatedButton(
                  onPressed: _canSubmit ? _submit : null,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 54)),
                  child: _loading
                      ? const SizedBox(width: 24, height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                      : const Text('حفظ كلمة المرور والدخول', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RuleRow extends StatelessWidget {
  const _RuleRow(this.label, this.valid, {this.optional = false});
  final String label;
  final bool valid;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    final color = valid ? AppColors.secondary : (optional ? AppColors.warning : null);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(
            valid
                ? Icons.check_circle_rounded
                : (optional ? Icons.radio_button_unchecked : Icons.radio_button_unchecked),
            size: 18,
            color: color,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: valid ? AppColors.secondary : null,
                    fontWeight: valid ? FontWeight.w600 : FontWeight.w400,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
