import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/theme/app_theme.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sections = [
      (
        'سجل الحضور والغياب',
        'نسبة الحضور لكل مقرر وتفاصيل الجلسات والإنذارات',
        Icons.fact_check_rounded,
        AppColors.secondary,
        '/attendance',
      ),
      (
        'كشف الدرجات والتقييم',
        'درجات أعمال الفصل والامتحانات والمتوسط التراكمي',
        Icons.grade_rounded,
        AppColors.primary,
        '/grades',
      ),
      (
        'الأعذار الطبية والغيابات',
        'تقديم عذر مرضي جديد ومتابعة حالة الاعتماد والإرفاق',
        Icons.medical_information_rounded,
        AppColors.warning,
        '/excuses',
      ),
      (
        'الإشعارات والتنبيهات',
        'إعلانات الكلية وتنبيهات الدكاترة العاجلة ومواعيد التكاليف',
        Icons.notifications_active_rounded,
        AppColors.error,
        '/announcements',
      ),
      (
        'تحليل الفهم والاستيعاب',
        'مؤشرات قياس الاستيعاب الذكي في مواضيع كل مقرر',
        Icons.insights_rounded,
        AppColors.violet,
        '/understanding',
      ),
      (
        'الخطة الدراسية التفاعلية',
        'مقررات الفصل والساعات المعتمدة والمتطلبات السابقة',
        Icons.account_tree_rounded,
        AppColors.info,
        '/study-plan',
      ),
      (
        'تقييم الجودة الأكاديمية (QA)',
        'استمارات تقييم المقررات وأعضاء هيئة التدريس',
        Icons.verified_user_rounded,
        AppColors.secondary,
        '/qa',
      ),
      (
        'إعدادات الحساب والأمان',
        'الوضع الليلي، صوت التنبيهات، البصمة، وتغيير كلمة المرور',
        Icons.settings_rounded,
        isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
        '/profile',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('الخدمات الطلابية')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          if (user != null)
            GestureDetector(
              onTap: () => context.push('/profile'),
              child: Container(
                decoration: AppDecorations.card(isDark: isDark, elevated: true),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.heroGradient,
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Center(
                        child: Text(
                          user.fullName.isNotEmpty ? user.fullName[0] : 'ط',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'رقم القيد: ${user.academicNumber}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 15,
                      color: AppColors.darkTextMuted,
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          ...sections.map((item) {
            final (title, subtitle, icon, color, route) = item;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () => context.push(route),
                child: Container(
                  decoration: AppDecorations.card(isDark: isDark),
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(icon, color: color, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: AppColors.darkTextMuted,
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
