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

    return Scaffold(
      appBar: AppBar(title: const Text('مؤشرات الفهم والاستيعاب')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(understandingProvider);
          await ref.read(understandingProvider.future);
        },
        child: asyncData.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(understandingProvider),
              ),
            ],
          ),
          data: (data) {
            final summary =
                Map<String, dynamic>.from(data['summary'] as Map? ?? {});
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

            final attAvg =
                (summary['overall_attendance_average'] as num?)?.toDouble() ?? 0;
            final undAvg =
                (summary['overall_understanding_average'] as num?)?.toDouble() ??
                    0;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              const Icon(Icons.psychology_rounded,
                                  color: AppColors.violet, size: 28),
                              const SizedBox(height: 6),
                              Text('${undAvg.toStringAsFixed(1)}%',
                                  style: theme.textTheme.headlineMedium),
                              Text('متوسط الاستيعاب',
                                  style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              const Icon(Icons.fact_check_rounded,
                                  color: AppColors.secondary, size: 28),
                              const SizedBox(height: 6),
                              Text('${attAvg.toStringAsFixed(1)}%',
                                  style: theme.textTheme.headlineMedium),
                              Text('متوسط الحضور',
                                  style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...courses.map((c) {
                  final hasEval = c['has_evaluation'] == true;
                  final score =
                      (c['understanding_score'] as num?)?.toDouble() ?? 0;
                  final topics = (c['topics'] as List? ?? [])
                      .map((e) => Map<String, dynamic>.from(e as Map))
                      .toList();
                  final color = !hasEval
                      ? AppColors.info
                      : (score >= 85
                          ? AppColors.secondary
                          : (score >= 70 ? AppColors.primary : AppColors.warning));

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      child: Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 14),
                          title: Text(c['course_name']?.toString() ?? '',
                              style: theme.textTheme.titleMedium),
                          subtitle: Text(
                            '${c['understanding_level'] ?? ''} • حضور ${c['attendance_rate'] ?? 0}%',
                            style: theme.textTheme.bodySmall,
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              hasEval ? '${score.toStringAsFixed(0)}%' : 'جديد',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          children: [
                            if (topics.isEmpty)
                              Text('لا توجد موضوعات مسجلة في توصيف المقرر بعد.',
                                  style: theme.textTheme.bodySmall)
                            else
                              ...topics.map((t) {
                                final comp = t['comprehension_rate'];
                                return Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: theme.colorScheme.outline),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              t['title']?.toString() ?? '',
                                              style: theme.textTheme.titleSmall,
                                            ),
                                          ),
                                          Text(
                                            comp != null
                                                ? '$comp%'
                                                : (t['status']?.toString() ?? ''),
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if ((t['recommendation']?.toString() ?? '')
                                          .isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          t['recommendation'].toString(),
                                          style: theme.textTheme.bodySmall,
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
