import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/providers/student_providers.dart';

class StudyPlanScreen extends ConsumerWidget {
  const StudyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final planAsync = ref.watch(studyPlanProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('الخطة الدراسية')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(studyPlanProvider);
          await ref.read(studyPlanProvider.future);
        },
        child: planAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(studyPlanProvider),
              ),
            ],
          ),
          data: (data) {
            final currentCourses = (data['current_term_courses'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
            final allLevels = (data['full_plan_levels'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
            final block = data['current_block'] as Map?;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          data['program_name']?.toString() ?? 'البرنامج الأكاديمي',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${data['current_level'] ?? ''} • ${data['current_semester'] ?? ''}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _PlanBadge(
                              'النظام: ${data['is_block_based'] == true ? 'بلوكات' : 'فصلي'}',
                              AppColors.primary,
                            ),
                            _PlanBadge(
                              'الساعات المعتمدة: ${data['total_term_credits'] ?? 0}',
                              AppColors.secondary,
                            ),
                            if (block != null)
                              _PlanBadge(
                                '${block['block_name'] ?? ''} (${block['duration_weeks'] ?? 0} أسابيع)',
                                AppColors.violet,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SectionHeader(
                  title: 'مقررات الفترة الحالية (${currentCourses.length})',
                  icon: Icons.menu_book_rounded,
                ),
                const SizedBox(height: 10),
                if (currentCourses.isEmpty)
                  const AppEmptyView(
                    title: 'لا توجد مقررات مسجلة في الخطة الحالية',
                    icon: Icons.menu_book_outlined,
                  )
                else
                  ...currentCourses.map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      c['course_name']?.toString() ?? '',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  Text(
                                    c['course_code']?.toString() ?? '',
                                    style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                c['description']?.toString() ?? '',
                                style: theme.textTheme.bodySmall,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                children: [
                                  Text('معتمدة: ${c['credit_hours']} س',
                                      style: theme.textTheme.labelMedium),
                                  Text('نظري: ${c['lecture_hours']} س',
                                      style: theme.textTheme.labelMedium),
                                  Text('عملي: ${c['lab_hours']} س',
                                      style: theme.textTheme.labelMedium),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'المتطلب السابق: ${c['prerequisites'] ?? 'لا يوجد'}',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (allLevels.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const SectionHeader(
                    title: 'هيكل مستويات البرنامج',
                    icon: Icons.account_tree_rounded,
                  ),
                  const SizedBox(height: 10),
                  ...allLevels.map((lvl) {
                    final semesters = (lvl['semesters'] as List? ?? [])
                        .map((e) => Map<String, dynamic>.from(e as Map))
                        .toList();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ExpansionTile(
                          title: Text(lvl['level_name']?.toString() ?? '',
                              style: theme.textTheme.titleMedium),
                          children: semesters
                              .map(
                                (s) => ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.chevron_left_rounded,
                                      size: 18),
                                  title: Text(s['semester_name']?.toString() ?? ''),
                                ),
                              )
                              .toList(),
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

class _PlanBadge extends StatelessWidget {
  const _PlanBadge(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
