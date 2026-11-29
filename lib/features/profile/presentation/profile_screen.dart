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
    final isDark = settings.themeMode == ThemeMode.dark;
    final pendingCount = ref.watch(offlineStatusProvider).pendingCount;

    final fullName = summary?.student.fullName ?? user?.fullName ?? '';
    final academicNumber = summary?.student.academicNumber ?? user?.academicNumber ?? '';
    final email = summary?.student.email ?? user?.email ?? '-';
    final college = summary?.student.collegeName ?? user?.collegeName ?? '-';
    final initials = fullName.isNotEmpty ? fullName[0] : 'ط';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Profile hero sliver
          SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(
                gradient: isDark
                    ? const LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [Color(0xFF0A0A14), Color(0xFF161630)])
                    : const LinearGradient(
                        begin: Alignment.topLeft, end: Alignment.bottomRight,
                        colors: [AppColors.primary, AppColors.primaryLight]),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
                  child: Column(
                    children: [
                      // Avatar
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Colors.white24, Colors.white10],
                              ),
                              border: Border.all(color: Colors.white30, width: 2),
                            ),
                          ),
                          Text(
                            initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        fullName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'رقم القيد: $academicNumber',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 13,
                        ),
                      ),
                      if (summary != null) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _HeroBadge(summary.student.levelName, Icons.layers_rounded),
                              Container(width: 1, height: 24, color: Colors.white30, margin: const EdgeInsets.symmetric(horizontal: 12)),
                              _HeroBadge(summary.student.groupName, Icons.group_rounded),
                              Container(width: 1, height: 24, color: Colors.white30, margin: const EdgeInsets.symmetric(horizontal: 12)),
                              _HeroBadge(college, Icons.school_rounded),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Personal info
                _SectionLabel('معلومات شخصية'),
                const SizedBox(height: 8),
                _GlassSection(isDark: isDark, children: [
                  _ProfileRow(Icons.email_outlined, 'البريد الجامعي', email, isDark: isDark),
                  _Divider(),
                  _ProfileRow(Icons.business_rounded, 'الكلية', college, isDark: isDark),
                  if (summary != null) ...[
                    _Divider(),
                    _ProfileRow(Icons.category_rounded, 'القسم', summary.student.departmentName, isDark: isDark),
                    _Divider(),
                    _ProfileRow(Icons.school_rounded, 'البرنامج', summary.student.programName, isDark: isDark),
                  ],
                ]),
                const SizedBox(height: 20),

                // Notifications
                _SectionLabel('الإشعارات والتنبيهات'),
                const SizedBox(height: 8),
                _GlassSection(isDark: isDark, children: [
                  _SwitchRow(
                    icon: Icons.volume_up_rounded,
                    iconColor: AppColors.primary,
                    title: 'صوت الإشعارات',
                    subtitle: 'تشغيل نغمة التنبيه عند وصول إعلان',
                    value: settings.soundEnabled,
                    onChanged: (v) => ref.read(settingsProvider.notifier).setSoundEnabled(v),
                    isDark: isDark,
                  ),
                  _Divider(),
                  _SwitchRow(
                    icon: Icons.vibration_rounded,
                    iconColor: AppColors.violet,
                    title: 'الاهتزاز مع الإشعارات',
                    value: settings.vibrationEnabled,
                    onChanged: (v) => ref.read(settingsProvider.notifier).setVibrationEnabled(v),
                    isDark: isDark,
                  ),
                  _Divider(),
                  _ActionRow(
                    icon: Icons.notifications_active_outlined,
                    iconColor: AppColors.info,
                    title: 'تجربة إشعار مع الصوت',
                    isDark: isDark,
                    onTap: () => NotificationService.instance.showAlert(
                      id: DateTime.now().millisecondsSinceEpoch % 100000,
                      title: 'UniHub Student — تنبيه نشط',
                      body: 'تم تفعيل الإشعارات بنجاح.',
                    ),
                  ),
                ]),
                const SizedBox(height: 20),

                // Security & App
                _SectionLabel('الأمان والمظهر'),
                const SizedBox(height: 8),
                _GlassSection(isDark: isDark, children: [
                  _SwitchRow(
                    icon: isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    iconColor: AppColors.warning,
                    title: 'المظهر الداكن',
                    value: isDark,
                    onChanged: (_) => ref.read(settingsProvider.notifier).toggleTheme(),
                    isDark: isDark,
                  ),
                  _Divider(),
                  _SwitchRow(
                    icon: Icons.fingerprint_rounded,
                    iconColor: AppColors.secondary,
                    title: 'الدخول بالبصمة',
                    subtitle: 'فتح الحساب سريعاً بالبصمة',
                    value: settings.biometricEnabled,
                    onChanged: (v) => ref.read(settingsProvider.notifier).setBiometricEnabled(v),
                    isDark: isDark,
                  ),
                  _Divider(),
                  _ActionRow(
                    icon: Icons.sync_rounded,
                    iconColor: AppColors.primary,
                    title: 'مزامنة البيانات',
                    subtitle: pendingCount > 0
                        ? '$pendingCount عناصر بانتظار الرفع'
                        : 'جميع البيانات محدثة',
                    isDark: isDark,
                    onTap: () async {
                      final report = await ref.read(offlineStatusProvider.notifier).syncNow();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text(
                          report.uploadedCount > 0
                              ? 'تم رفع ${report.uploadedCount} مهام بنجاح!'
                              : (report.remainingCount > 0
                                  ? 'تعذرت المزامنة، تحقق من الاتصال.'
                                  : 'لا توجد مهام معلقة.'),
                        ),
                      ));
                    },
                  ),
                  _Divider(),
                  _ActionRow(
                    icon: Icons.lock_reset_rounded,
                    iconColor: AppColors.error,
                    title: 'تغيير كلمة المرور',
                    isDark: isDark,
                    onTap: () => context.push('/change-password?optional=1'),
                    showArrow: true,
                  ),
                ]),
                const SizedBox(height: 28),

                // Logout
                OutlinedButton.icon(
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('تسجيل الخروج'),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.title);
  final String title;
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4, bottom: 2),
      child: Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      )),
    );
  }
}

class _GlassSection extends StatelessWidget {
  const _GlassSection({required this.children, required this.isDark});
  final List<Widget> children;
  final bool isDark;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.07),
        ),
        boxShadow: isDark ? [] : [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Divider(height: 1, indent: 56, color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.3));
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow(this.icon, this.label, this.value, {required this.isDark});
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;
  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty || value == '-') return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Text(label, style: theme.textTheme.bodySmall),
          const Spacer(),
          Flexible(
            child: Text(value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon, required this.iconColor, required this.title,
    required this.value, required this.onChanged, required this.isDark,
    this.subtitle,
  });
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isDark;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                if (subtitle != null)
                  Text(subtitle!, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.primary,
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon, required this.iconColor, required this.title,
    required this.onTap, required this.isDark,
    this.subtitle, this.showArrow = false,
  });
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isDark;
  final bool showArrow;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  if (subtitle != null)
                    Text(subtitle!, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Icon(
              showArrow ? Icons.arrow_forward_ios_rounded : Icons.play_arrow_rounded,
              size: 16,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge(this.text, this.icon);
  final String text;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: Colors.white70),
        const SizedBox(height: 4),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
