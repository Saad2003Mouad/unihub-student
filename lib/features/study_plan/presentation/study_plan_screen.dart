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
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('الخطة الدراسية')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(studyPlanProvider);
          await ref.read(studyPlanProvider.future);
        },
        child: planAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(children: [
            const SizedBox(height: 80),
            AppErrorView(message: err.toString(), onRetry: () => ref.invalidate(studyPlanProvider)),
          ]),
          data: (data) {
            final currentCourses = (data['current_term_courses'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
            final allLevels = (data['full_plan_levels'] as List? ?? [])
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
            final block = data['current_block'] as Map?;
            final isBlockBased = data['is_block_based'] == true;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                // Program hero card
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: isDark
                        ? const LinearGradient(
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [Color(0xFF1A1A2E), Color(0xFF16213E)])
                        : const LinearGradient(
                            begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [AppColors.primary, AppColors.primaryLight]),
                  ),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.school_rounded,
                                color: Colors.white, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              data['program_name']?.toString() ?? 'البرنامج الأكاديمي',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '${data['current_level'] ?? ''} • ${data['current_semester'] ?? ''}',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _WhiteBadge(isBlockBased ? 'نظام البلوكات' : 'نظام فصلي'),
                          _WhiteBadge('${data['total_term_credits'] ?? 0} ساعة معتمدة'),
                          if (block != null)
                            _WhiteBadge('${block['block_name'] ?? ''} · ${block['duration_weeks'] ?? 0} أسابيع'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  title: 'مقررات الفترة الحالية (${currentCourses.length})',
                  icon: Icons.menu_book_rounded,
                ),
                const SizedBox(height: 10),
                if (currentCourses.isEmpty)
                  const AppEmptyView(
                    title: 'لا توجد مقررات في الخطة الحالية',
                    icon: Icons.menu_book_outlined,
                  )
                else
                  ...currentCourses.map((c) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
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
                                  style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  c['course_code']?.toString() ?? '',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if ((c['description']?.toString() ?? '').isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              c['description'].toString(),
                              style: theme.textTheme.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _InfoChip(Icons.credit_score_rounded, '${c['credit_hours']} ساعات'),
                              const SizedBox(width: 8),
                              _InfoChip(Icons.class_rounded, 'نظري: ${c['lecture_hours']}'),
                              const SizedBox(width: 8),
                              _InfoChip(Icons.science_rounded, 'عملي: ${c['lab_hours']}'),
                            ],
                          ),
                          if ((c['prerequisites']?.toString() ?? '').isNotEmpty &&
                              c['prerequisites'].toString() != 'null') ...[
                            const SizedBox(height: 8),
                            Text(
                              'المتطلب السابق: ${c['prerequisites']}',
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  )),
                if (allLevels.isNotEmpty) ...[
                  const SizedBox(height: 20),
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
                      child: Container(
                        decoration: AppDecorations.card(isDark: isDark),
                        child: Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            title: Text(lvl['level_name']?.toString() ?? '',
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            children: semesters.map((s) => ListTile(
                              dense: true,
                              leading: Container(
                                width: 32, height: 32,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.chevron_left_rounded,
                                    size: 18, color: AppColors.primary),
                              ),
                              title: Text(s['semester_name']?.toString() ?? ''),
                            )).toList(),
                          ),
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

class _WhiteBadge extends StatelessWidget {
  const _WhiteBadge(this.label);
  final String label;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600)),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.icon, this.label);
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.07) : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.primary),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
