import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/auth_models.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifierCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _offlineModeChecked = false;
  bool _loading = false;
  bool _canUseBiometric = false;
  AuthUser? _cachedOfflineUser;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initSavedCredentials();
  }

  Future<void> _initSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getString(AppConstants.keySavedIdentifier) ??
        prefs.getString(AppConstants.keyOfflineBackupIdentifier);
    if (savedId != null && savedId.isNotEmpty) {
      _identifierCtrl.text = savedId;
    }

    final offlineBackup =
        await ref.read(authProvider.notifier).getOfflineBackupUser();
    if (mounted && offlineBackup != null) {
      setState(() => _cachedOfflineUser = offlineBackup);
    }

    final hasSavedBio =
        await ref.read(authProvider.notifier).hasSavedBiometricCredentials();
    final bioSetting = ref.read(settingsProvider).biometricEnabled;
    if (hasSavedBio && bioSetting) {
      try {
        final localAuth = LocalAuthentication();
        final supported =
            await localAuth.canCheckBiometrics || await localAuth.isDeviceSupported();
        if (mounted && supported) {
          setState(() => _canUseBiometric = true);
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _identifierCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_offlineModeChecked) {
      await _submitOffline();
      return;
    }
    FocusScope.of(context).unfocus();

    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authProvider.notifier).login(
            identifier: _identifierCtrl.text,
            password: _passwordCtrl.text,
            rememberMe: _rememberMe,
          );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isNetworkUnreachable && _cachedOfflineUser != null) {
        setState(() {
          _errorMessage =
              'تعذر الاتصال بالإنترنت. فعّل خيار "الدخول بدون إنترنت" بالأسفل وأدخل رقم القيد وكلمة المرور للتحقق وتصفح بياناتك المحفوظة.';
        });
      } else {
        setState(() => _errorMessage = e.message);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitOffline() async {
    // التحقق من كلمة المرور قبل الدخول بدون إنترنت
    if (_passwordCtrl.text.trim().isEmpty) {
      setState(() => _errorMessage = 'يرجى إدخال كلمة المرور للتحقق من هويتك.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authProvider.notifier).loginOffline(
            typedIdentifier: _identifierCtrl.text,
            typedPassword: _passwordCtrl.text,
          );
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loginWithBiometric() async {
    try {
      final auth = LocalAuthentication();
      final authenticated = await auth.authenticate(
        localizedReason: 'تأكيد الهوية للدخول السريع إلى حسابك الطلابي',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (!authenticated) return;

      setState(() {
        _loading = true;
        _errorMessage = null;
      });
      await ref.read(authProvider.notifier).loginWithSavedBiometrics();
    } catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showServerConfigSheet() {
    final settings = ref.read(settingsProvider);
    final urlCtrl = TextEditingController(text: settings.serverUrl);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.dns_rounded, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Text('إعداد خادم الجامعة (API)',
                    style: Theme.of(ctx).textTheme.titleLarge),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'يمكنك التبديل بين الخادم السحابي أو سيرفر شبكة الجامعة المحلية (LAN/Intranet):',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            TextField(
              controller: urlCtrl,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                hintText: 'http://192.168.1.100:8000/api/v1',
                prefixIcon: Icon(Icons.link_rounded),
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('سيرفر تجريبي'),
                  onPressed: () =>
                      urlCtrl.text = 'https://test-uni-hub-api.vercel.app/api/v1',
                ),
                ActionChip(
                  label: const Text('سيرفر محلي (Localhost)'),
                  onPressed: () =>
                      urlCtrl.text = 'http://10.0.2.2:8000/api/v1',
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      await ref.read(settingsProvider.notifier).setServerUrl(null);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('استعادة الافتراضي'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await ref
                          .read(settingsProvider.notifier)
                          .setServerUrl(urlCtrl.text);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('حفظ الإعدادات'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          // إضاءة خلفية دائرية خافتة تمنح التطبيق عمقاً بصرياً فخماً
          if (isDark)
            Positioned(
              top: -60,
              right: -60,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withValues(alpha: 0.15),
                ),
              ),
            ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: IconButton(
                          tooltip: 'إعدادات الخادم',
                          onPressed: _showServerConfigSheet,
                          icon: const Icon(Icons.tune_rounded, size: 20),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.08)
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: IconButton(
                          tooltip: 'تبديل المظهر',
                          onPressed: () =>
                              ref.read(settingsProvider.notifier).toggleTheme(),
                          icon: Icon(
                            isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  // شعار التطبيق مع حلقة توهج
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.35),
                            AppColors.violet.withValues(alpha: 0.2),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.25),
                            blurRadius: 28,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 84,
                          height: 84,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'UniHub Student',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'بوابة الطالب الذكية • تسجيل الدخول برقم القيد أو البريد الجامعي',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 26),
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              color: AppColors.error, size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('رقم القيد أو البريد الجامعي',
                            style: theme.textTheme.labelLarge),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _identifierCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            hintText: 'مثال: 202400150 أو student@uni.edu',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'يرجى إدخال رقم القيد أو البريد الجامعي';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _offlineModeChecked
                              ? 'كلمة المرور (للتحقق من هويتك)'
                              : 'كلمة المرور',
                          style: theme.textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          textDirection: TextDirection.ltr,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            hintText: '••••••••',
                            prefixIcon:
                                const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (v) {
                            if (v == null || v.isEmpty) {
                              return 'يرجى إدخال كلمة المرور';
                            }
                            if (!_offlineModeChecked && v.length < 4) {
                              return 'كلمة المرور قصيرة جداً';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        // بطاقة خيار الدخول بدون إنترنت بتصميم أنيق فاخر
                        GestureDetector(
                          onTap: () => setState(() {
                            _offlineModeChecked = !_offlineModeChecked;
                            if (_offlineModeChecked &&
                                _identifierCtrl.text.trim().isEmpty &&
                                _cachedOfflineUser != null) {
                              _identifierCtrl.text = _cachedOfflineUser!
                                      .academicNumber
                                      .isNotEmpty
                                  ? _cachedOfflineUser!.academicNumber
                                  : _cachedOfflineUser!.email;
                            }
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: _offlineModeChecked
                                  ? AppColors.warning.withValues(alpha: 0.14)
                                  : (isDark
                                      ? AppColors.darkSurface
                                      : AppColors.lightSurface),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: _offlineModeChecked
                                    ? AppColors.warning
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : AppColors.lightBorder),
                                width: _offlineModeChecked ? 1.6 : 1.1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Checkbox(
                                  value: _offlineModeChecked,
                                  activeColor: AppColors.warning,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  onChanged: (v) => setState(() {
                                    _offlineModeChecked = v ?? false;
                                    if (_offlineModeChecked &&
                                        _identifierCtrl.text.trim().isEmpty &&
                                        _cachedOfflineUser != null) {
                                      _identifierCtrl.text = _cachedOfflineUser!
                                              .academicNumber
                                              .isNotEmpty
                                          ? _cachedOfflineUser!.academicNumber
                                          : _cachedOfflineUser!.email;
                                    }
                                  }),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'الدخول بدون إنترنت (وضع أوفلاين)',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          color: _offlineModeChecked
                                              ? AppColors.warning
                                              : theme.textTheme.titleMedium
                                                  ?.color,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        _cachedOfflineUser != null
                                            ? 'التحقق بكلمة المرور للحساب المحفوظ (${_cachedOfflineUser!.fullName})'
                                            : 'يتطلب مزامنة أولى بالإنترنت لحفظ بياناتك',
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: _offlineModeChecked
                                        ? AppColors.warning
                                            .withValues(alpha: 0.2)
                                        : Colors.transparent,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.wifi_off_rounded,
                                    size: 18,
                                    color: _offlineModeChecked
                                        ? AppColors.warning
                                        : theme.textTheme.bodySmall?.color,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (!_offlineModeChecked)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Checkbox(
                                    value: _rememberMe,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    onChanged: (v) => setState(
                                        () => _rememberMe = v ?? true),
                                  ),
                                  Text('تذكرني',
                                      style: theme.textTheme.bodySmall),
                                ],
                              ),
                              TextButton(
                                onPressed: () =>
                                    context.push('/forgot-password'),
                                child: const Text(
                                  'نسيت كلمة المرور؟',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loading ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _offlineModeChecked
                                ? AppColors.warning
                                : AppColors.primary,
                          ),
                          icon: _loading
                              ? const SizedBox.shrink()
                              : Icon(_offlineModeChecked
                                  ? Icons.offline_bolt_rounded
                                  : Icons.login_rounded),
                          label: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _offlineModeChecked
                                      ? 'دخول بدون إنترنت'
                                      : 'تسجيل الدخول',
                                  style: TextStyle(
                                    color: _offlineModeChecked
                                        ? Colors.black
                                        : Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                        ),
                        if (_canUseBiometric && !_offlineModeChecked) ...[
                          const SizedBox(height: 14),
                          OutlinedButton.icon(
                            onPressed: _loading ? null : _loginWithBiometric,
                            icon: const Icon(Icons.fingerprint_rounded,
                                size: 24, color: AppColors.primary),
                            label: const Text('الدخول السريع بالبصمة'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.2),
                        width: 1.1,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.verified_user_outlined,
                            size: 20, color: AppColors.primary),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'يعمل التطبيق بالإنترنت وبدونه: تصفح جدولك ودرجاتك وسجل تكاليفك، وعند عودة الاتصال تُرفع بياناتك تلقائياً دون أي فقدان.',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
