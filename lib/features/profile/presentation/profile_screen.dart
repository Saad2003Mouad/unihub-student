import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/offline_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../student/providers/student_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final settings = ref.watch(settingsProvider);
    final summary = ref.watch(portalSummaryProvider).valueOrNull;
    final theme = Theme.of(context);
    final isDark = settings.themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('الملف الشخصي والإعدادات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.16),
                    child: Text(
                      (user?.fullName.isNotEmpty ?? false)
                          ? user!.fullName[0]
                          : 'ط',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    summary?.student.fullName ?? user?.fullName ?? '',
                    style: theme.textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'رقم القيد: ${summary?.student.academicNumber ?? user?.academicNumber ?? ''}',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  _DetailLine('البريد الجامعي', summary?.student.email ?? user?.email ?? '-'),
                  _DetailLine('الكلية', summary?.student.collegeName ?? user?.collegeName ?? '-'),
                  if (summary != null) ...[
                    _DetailLine('القسم', summary.student.departmentName),
                    _DetailLine('البرنامج', summary.student.programName),
                    _DetailLine('المستوى', summary.student.levelName),
                    _DetailLine('المجموعة', summary.student.groupName),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('الإشعارات والتنبيهات', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('صوت الإشعارات والتنبيهات'),
                  subtitle: const Text('تشغيل نغمة التنبيه عند وصول إعلان أو موعد'),
                  secondary: const Icon(Icons.volume_up_rounded),
                  value: settings.soundEnabled,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setSoundEnabled(v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('الاهتزاز مع الإشعارات'),
                  secondary: const Icon(Icons.vibration_rounded),
                  value: settings.vibrationEnabled,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setVibrationEnabled(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.notifications_active_outlined,
                      color: AppColors.primary),
                  title: const Text('تجربة إشعار مع الصوت الآن'),
                  trailing: const Icon(Icons.play_arrow_rounded),
                  onTap: () => NotificationService.instance.showAlert(
                    id: DateTime.now().millisecondsSinceEpoch % 100000,
                    title: 'يونيهاب طالب — تنبيه نشط',
                    body: 'تم تفعيل الإشعارات والتنبيهات الصوتية بنجاح.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('الأمان والمظهر', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('المظهر الداكن'),
                  secondary: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  ),
                  value: isDark,
                  onChanged: (_) =>
                      ref.read(settingsProvider.notifier).toggleTheme(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('الدخول بالبصمة'),
                  subtitle: const Text('فتح الحساب سريعاً بالبصمة عند العودة للتطبيق'),
                  secondary: const Icon(Icons.fingerprint_rounded),
                  value: settings.biometricEnabled,
                  onChanged: (v) =>
                      ref.read(settingsProvider.notifier).setBiometricEnabled(v),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.sync_rounded, color: AppColors.primary),
                  title: const Text('مزامنة البيانات والملفات المعلّقة'),
                  subtitle: Text(
                    ref.watch(offlineStatusProvider).pendingCount > 0
                        ? 'يوجد ${ref.watch(offlineStatusProvider).pendingCount} عناصر بانتظار الرفع'
                        : 'جميع البيانات محدثة ومزامنة',
                  ),
                  onTap: () async {
                    final report =
                        await ref.read(offlineStatusProvider.notifier).syncNow();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          report.uploadedCount > 0
                              ? 'تم رفع ${report.uploadedCount} مهام بنجاح!'
                              : (report.remainingCount > 0
                                  ? 'تعذرت المزامنة، تحقق من الاتصال بالإنترنت.'
                                  : 'لا توجد مهام معلقة للمزامنة.'),
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.lock_reset_rounded),
                  title: const Text('تغيير كلمة المرور'),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
                  onTap: () => context.push('/change-password?optional=1'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error.withValues(alpha: 0.14),
              foregroundColor: AppColors.error,
            ),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('تسجيل الخروج'),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
