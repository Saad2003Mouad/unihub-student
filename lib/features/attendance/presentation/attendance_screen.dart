import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/providers/student_providers.dart';

class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attAsync = ref.watch(attendanceProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل الحضور والغياب'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(attendanceProvider);
          await ref.read(attendanceProvider.future);
        },
        child: attAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(attendanceProvider),
              ),
            ],
          ),
          data: (data) {
            final courses = (data['courses'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
            final logs = (data['recent_logs'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();

            if (courses.isEmpty && logs.isEmpty) {
              return const AppEmptyView(
                title: 'لا توجد سجلات حضور بعد',
                subtitle: 'ستظهر تفاصيل الحضور لكل مقرر بعد تسجيل الجلسات الفعلية.',
                icon: Icons.fact_check_outlined,
              );
            }

            // حساب النسبة الإجمالية الدقيقة من الجلسات الفعلية فقط (دون إنقاص المعدل بالمقررات التي لم تبدأ جلساتها)
            double totalRate = 0;
            int sumSessions = 0;
            int sumPositive = 0;
            for (final c in courses) {
              final s = (c['total_sessions'] as num?)?.toInt() ?? 0;
              final att = (c['attended'] as num?)?.toInt() ?? 0;
              final exc = (c['excused'] as num?)?.toInt() ?? 0;
              sumSessions += s;
              sumPositive += (att + exc);
            }
            if (sumSessions > 0) {
              totalRate = ((sumPositive / sumSessions) * 100).clamp(0.0, 100.0);
            } else {
              final coursesWithSessions = courses.where(
                (c) => ((c['total_sessions'] as num?)?.toInt() ?? 0) > 0,
              ).toList();
              if (coursesWithSessions.isNotEmpty) {
                final sum = coursesWithSessions.fold<double>(
                    0, (acc, c) => acc + ((c['rate'] as num?)?.toDouble() ?? 0));
                totalRate = sum / coursesWithSessions.length;
              }
            }

            final hasSessions = sumSessions > 0;
            final totalColor = !hasSessions
                ? AppColors.info
                : (totalRate >= 85
                    ? AppColors.secondary
                    : (totalRate >= 75 ? AppColors.warning : AppColors.error));

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              children: [
                // لوحة النسبة الإجمالية الفاخرة
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? AppColors.darkCardElevatedGradient
                          : [Colors.white, const Color(0xFFF1F5F9)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : AppColors.lightBorder,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 82,
                            height: 82,
                            child: CircularProgressIndicator(
                              value: (totalRate / 100).clamp(0.0, 1.0),
                              strokeWidth: 9,
                              backgroundColor:
                                  totalColor.withValues(alpha: 0.16),
                              valueColor: AlwaysStoppedAnimation(totalColor),
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Text(
                            '${totalRate.toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: totalColor,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'المعدل العام للحضور',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              !hasSessions
                                  ? 'لم تبدأ جلسات مسجلة حتى الآن؛ ستُحسب النسبة تلقائياً فور انعقاد المحاضرات.'
                                  : (totalRate >= 85
                                      ? 'سجلك الأكاديمي ممتاز وتجاوزت الحد الأدنى للأمان.'
                                      : (totalRate >= 75
                                          ? 'تنبيه: اقتربت نسبة حضورك من حد الإنذار (75%).'
                                          : 'تحذير حرج: نسبة الحضور تستوجب مراجعة شؤون الطلاب.')),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (courses.isNotEmpty) ...[
                  const SectionHeader(
                    title: 'تفاصيل الحضور حسب المقررات',
                    icon: Icons.bar_chart_rounded,
                  ),
                  const SizedBox(height: 12),
                  ...courses.map((c) {
                    final rate = (c['rate'] as num?)?.toDouble() ?? 0;
                    final level = c['status_level']?.toString() ?? 'safe';
                    final color = level == 'deprived'
                        ? AppColors.error
                        : (level == 'warning'
                            ? AppColors.warning
                            : AppColors.secondary);
                    final levelLabel = level == 'deprived'
                        ? 'محروم (< 75%)'
                        : (level == 'warning'
                            ? 'إنذار حضور'
                            : (level == 'no_sessions' ? 'بدون جلسات' : 'آمن'));

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Container(
                        decoration: AppDecorations.card(isDark: isDark),
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    c['course_name']?.toString() ?? '',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                StatusPill(
                                  label: levelLabel,
                                  color: color,
                                  icon: level == 'deprived'
                                      ? Icons.warning_rounded
                                      : (level == 'warning'
                                          ? Icons.priority_high_rounded
                                          : Icons.check_circle_outline_rounded),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: (rate / 100).clamp(0.0, 1.0),
                                minHeight: 9,
                                backgroundColor: color.withValues(alpha: 0.14),
                                valueColor: AlwaysStoppedAnimation(color),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'النسبة: ${rate.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  'حضور ${c['attended'] ?? 0} • عذر ${c['excused'] ?? 0} • غياب ${c['absent'] ?? 0}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
                if (logs.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const SectionHeader(
                    title: 'آخر سجلات الحضور المسجلة',
                    icon: Icons.history_rounded,
                  ),
                  const SizedBox(height: 12),
                  ...logs.map((log) {
                    final rawStatus = log['status'];
                    final statusStr = rawStatus?.toString().trim().toLowerCase() ?? '0';
                    final isPresent = rawStatus == 1 ||
                        statusStr == '1' ||
                        statusStr == 'present';
                    final isExcused = rawStatus == 2 ||
                        statusStr == '2' ||
                        statusStr == 'excused';
                    final color = isPresent
                        ? AppColors.secondary
                        : (isExcused ? AppColors.warning : AppColors.error);
                    final method = log['method']?.toString() ?? '';
                    final label = isPresent
                        ? (method == 'QR' || method == 'يدوي'
                            ? 'حاضر ($method)'
                            : 'حاضر')
                        : (isExcused ? 'بعذر' : 'غائب');
                    final detailText = log['status_text']?.toString() ??
                        log['session_topic']?.toString() ??
                        'محاضرة';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        decoration: AppDecorations.card(isDark: isDark),
                        child: ListTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isPresent
                                  ? Icons.check_circle_rounded
                                  : (isExcused
                                      ? Icons.medical_information_rounded
                                      : Icons.cancel_rounded),
                              color: color,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            log['course_name']?.toString() ?? '',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            '${log['date'] ?? ''} • $detailText',
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: StatusPill(label: label, color: color),
                        ),
                      ),
                    );
                  }),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
