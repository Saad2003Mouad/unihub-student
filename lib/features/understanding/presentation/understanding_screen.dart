import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/providers/student_providers.dart';

class UnderstandingScreen extends ConsumerWidget {
  const UnderstandingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncData = ref.watch(understandingProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('مؤشرات الفهم والاستيعاب')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(understandingProvider);
          await ref.read(understandingProvider.future);
        },
        child: asyncData.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(children: [
            const SizedBox(height: 80),
            AppErrorView(message: err.toString(), onRetry: () => ref.invalidate(understandingProvider)),
          ]),
          data: (data) {
            final summary = Map<String, dynamic>.from(data['summary'] as Map? ?? {});
            final courses = (data['courses_analytics'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();

            if (courses.isEmpty) {
              return const AppEmptyView(
                title: 'لا توجد بيانات استيعاب بعد',
                subtitle: 'شارك في أسئلة المحاضرات التفاعلية لتتبع مستوى فهمك.',
                icon: Icons.insights_outlined,
              );
            }

            final attAvg = (summary['overall_attendance_average'] as num?)?.toDouble() ?? 0;
            final undAvg = (summary['overall_understanding_average'] as num?)?.toDouble() ?? 0;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // Overview cards row
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        value: '${undAvg.toStringAsFixed(1)}%',
                        label: 'متوسط الاستيعاب',
                        icon: Icons.psychology_rounded,
                        color: AppColors.violet,
                        isDark: isDark,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        value: '${attAvg.toStringAsFixed(1)}%',
                        label: 'متوسط الحضور',
                        icon: Icons.fact_check_rounded,
                        color: AppColors.secondary,
                        isDark: isDark,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  title: 'تحليل المقررات (${courses.length})',
                  icon: Icons.bar_chart_rounded,
                ),
                const SizedBox(height: 12),
                ...courses.map((c) {
                  final hasEval = c['has_evaluation'] == true;
                  final score = (c['understanding_score'] as num?)?.toDouble() ?? 0;
                  final topics = (c['topics'] as List? ?? [])
                      .map((e) => Map<String, dynamic>.from(e as Map))
                      .toList();
                  final color = !hasEval
                      ? AppColors.info
                      : (score >= 85
                          ? AppColors.secondary
                          : (score >= 70 ? AppColors.primary : AppColors.warning));
                  final scoreLabel = hasEval ? '${score.toStringAsFixed(0)}%' : 'جديد';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      decoration: AppDecorations.card(isDark: isDark),
                      child: Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          tilePadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Center(
                              child: Text(
                                scoreLabel,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            c['course_name']?.toString() ?? '',
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${c['understanding_level'] ?? ''} • حضور ${c['attendance_rate'] ?? 0}%',
                            style: theme.textTheme.bodySmall,
                          ),
                          children: [
                            // Progress bar
                            if (hasEval) ...[
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: (score / 100).clamp(0.0, 1.0),
                                  minHeight: 6,
                                  valueColor: AlwaysStoppedAnimation(color),
                                  backgroundColor: color.withValues(alpha: 0.12),
                                ),
                              ),
                              const SizedBox(height: 14),
                            ],
                            if (topics.isEmpty)
                              Text('لا توجد موضوعات مسجلة بعد.',
                                  style: theme.textTheme.bodySmall)
                            else
                              ...topics.map((t) {
                                final comp = t['comprehension_rate'];
                                return Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.04)
                                        : Colors.black.withValues(alpha: 0.03),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.08),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(t['title']?.toString() ?? '',
                                                style: theme.textTheme.titleSmall),
                                            if ((t['recommendation']?.toString() ?? '').isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(t['recommendation'].toString(),
                                                  style: theme.textTheme.bodySmall),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (comp != null) ...[
                                        const SizedBox(width: 10),
                                        Text(
                                          '$comp%',
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
    required this.isDark,
  });
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: isDark
              ? [color.withValues(alpha: 0.15), color.withValues(alpha: 0.05)]
              : [color.withValues(alpha: 0.1), color.withValues(alpha: 0.03)],
        ),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(
            color: color, fontSize: 22, fontWeight: FontWeight.w800,
          )),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
