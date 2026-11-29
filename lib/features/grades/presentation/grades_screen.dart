import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/providers/student_providers.dart';

class GradesScreen extends ConsumerWidget {
  const GradesScreen({super.key});

  (String, Color) _letterGrade(double p) {
    if (p >= 90) return ('A+', AppColors.secondary);
    if (p >= 85) return ('A', AppColors.secondary);
    if (p >= 80) return ('B+', AppColors.primary);
    if (p >= 75) return ('B', AppColors.primary);
    if (p >= 70) return ('C+', AppColors.warning);
    if (p >= 65) return ('C', AppColors.warning);
    if (p >= 50) return ('D', const Color(0xFFF97316));
    return ('F', AppColors.error);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gradesAsync = ref.watch(gradesProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('كشف الدرجات والتقييمات'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(gradesProvider);
          await ref.read(gradesProvider.future);
        },
        child: gradesAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(gradesProvider),
              ),
            ],
          ),
          data: (courses) {
            if (courses.isEmpty) {
              return const AppEmptyView(
                title: 'لا توجد درجات مرصودة حالياً',
                subtitle: 'ستظهر درجات الأعمال والاختبارات فور رصدها من أعضاء هيئة التدريس.',
                icon: Icons.grade_outlined,
              );
            }

            // حساب متوسط الدرجات
            double avgPct = 0;
            int countWithGrades = 0;
            for (final c in courses) {
              final pct = (c['percentage'] as num?)?.toDouble() ?? 0;
              final max = (c['max_score'] as num?)?.toDouble() ?? 0;
              if (max > 0) {
                avgPct += pct;
                countWithGrades++;
              }
            }
            if (countWithGrades > 0) avgPct /= countWithGrades;

            final (overallLetter, overallColor) = _letterGrade(avgPct);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              children: [
                // بطاقة ملخص المعدل التراكمي الفاخرة
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: AppColors.heroGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            countWithGrades > 0 ? overallLetter : '--',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'متوسط الأداء الأكاديمي',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              countWithGrades > 0
                                  ? '${avgPct.toStringAsFixed(1)}%'
                                  : 'في انتظار الرصد',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'المقررات المشمولة: $countWithGrades من أصل ${courses.length}',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                const SectionHeader(
                  title: 'تفاصيل درجات المقررات',
                  icon: Icons.assignment_turned_in_rounded,
                ),
                const SizedBox(height: 12),
                ...courses.map((c) {
                  final total = (c['total_score'] as num?)?.toDouble() ?? 0;
                  final max = (c['max_score'] as num?)?.toDouble() ?? 0;
                  final pct = (c['percentage'] as num?)?.toDouble() ?? 0;
                  final (letter, color) = _letterGrade(pct);
                  final assessments = (c['assessments'] as List? ?? [])
                      .map((e) => Map<String, dynamic>.from(e as Map))
                      .toList();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Container(
                      decoration: AppDecorations.card(isDark: isDark),
                      child: Theme(
                        data: theme.copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                          tilePadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          childrenPadding:
                              const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: color.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                max > 0 ? letter : '--',
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            c['course_name']?.toString() ?? '',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          subtitle: Text(
                            max > 0
                                ? 'المجموع: ${total.toStringAsFixed(1)} / ${max.toStringAsFixed(1)} (${pct.toStringAsFixed(1)}%)'
                                : 'لم تُضف عناصر تقييم بعد',
                            style: theme.textTheme.bodySmall,
                          ),
                          children: [
                            if (assessments.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 10),
                                child: Text('لا توجد عناصر تقييم مسجلة.'),
                              )
                            else
                              ...assessments.map((ass) {
                                final score =
                                    (ass['score'] as num?)?.toDouble() ?? 0;
                                final m =
                                    (ass['max_score'] as num?)?.toDouble() ?? 0;
                                final ratio =
                                    m > 0 ? (score / m).clamp(0.0, 1.0) : 0.0;
                                return Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            ass['name']?.toString() ?? 'تقييم',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            '${score.toStringAsFixed(1)} / ${m.toStringAsFixed(1)}',
                                            style: TextStyle(
                                              color: color,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius:
                                            BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: ratio,
                                          minHeight: 7,
                                          backgroundColor:
                                              color.withValues(alpha: 0.12),
                                          valueColor:
                                              AlwaysStoppedAnimation(color),
                                        ),
                                      ),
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
