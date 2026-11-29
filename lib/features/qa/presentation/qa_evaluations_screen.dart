import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/offline_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/providers/student_providers.dart';

class QaEvaluationsScreen extends ConsumerWidget {
  const QaEvaluationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qaAsync = ref.watch(qaPendingProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('تقييم الجودة الأكاديمية')),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(qaPendingProvider);
          await ref.read(qaPendingProvider.future);
        },
        child: qaAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(children: [
            const SizedBox(height: 80),
            AppErrorView(message: err.toString(), onRetry: () => ref.invalidate(qaPendingProvider)),
          ]),
          data: (list) {
            if (list.isEmpty) {
              return const AppEmptyView(
                title: 'لا توجد تقييمات جودة معلقة',
                subtitle: 'شكراً لك! لقد أتممت جميع الاستمارات المطلوبة.',
                icon: Icons.verified_rounded,
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final item = list[idx];
                final canEval = item['can_evaluate'] == true;
                final eligible = item['is_eligible_attendance'] == true;
                final att = (item['student_attendance'] as num?)?.toDouble() ?? 0;
                final statusColor = canEval ? AppColors.secondary : AppColors.error;

                return Container(
                  decoration: AppDecorations.card(isDark: isDark),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          StatusPill(
                            label: canEval ? 'متاح للتقييم' : 'غير مؤهل',
                            color: statusColor,
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item['lecture_type']?.toString() ?? '',
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item['course_name']?.toString() ?? '',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.person_rounded, size: 14,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                          const SizedBox(width: 5),
                          Text(
                            item['lecturer_name']?.toString() ?? '',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('نسبة حضورك', style: theme.textTheme.labelMedium),
                          Text(
                            '$att% (المطلوب ${item['required_attendance']}%)',
                            style: TextStyle(
                              color: eligible ? AppColors.secondary : AppColors.error,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: (att / 100).clamp(0.0, 1.0),
                          minHeight: 8,
                          valueColor: AlwaysStoppedAnimation(
                            eligible ? AppColors.secondary : AppColors.error,
                          ),
                          backgroundColor: (eligible ? AppColors.secondary : AppColors.error)
                              .withValues(alpha: 0.12),
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (canEval)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _openFormSheet(context, ref, item),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 46),
                            ),
                            icon: const Icon(Icons.rate_review_rounded, size: 18),
                            label: const Text('بدء استمارة التقييم'),
                          ),
                        )
                      else if (item['rejection_reason'] != null)
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.info_outline_rounded, size: 15, color: AppColors.error),
                              const SizedBox(width: 8),
                              Expanded(child: Text(
                                item['rejection_reason'].toString(),
                                style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error),
                              )),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<void> _openFormSheet(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> evaluation,
  ) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _QaFormSheet(ref: ref, evaluation: evaluation),
    );

    if (submitted == true) {
      ref.invalidate(qaPendingProvider);
    }
  }
}

class _QaFormSheet extends StatefulWidget {
  const _QaFormSheet({required this.ref, required this.evaluation});
  final WidgetRef ref;
  final Map<String, dynamic> evaluation;

  @override
  State<_QaFormSheet> createState() => _QaFormSheetState();
}

class _QaFormSheetState extends State<_QaFormSheet> {
  Map<String, dynamic>? _form;
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  final Map<int, int> _answers = {};

  @override
  void initState() {
    super.initState();
    _loadForm();
  }

  Future<void> _loadForm() async {
    try {
      final campaignId = (widget.evaluation['campaign_id'] as num).toInt();
      final form = await widget.ref.read(studentRepositoryProvider).getQaForm(campaignId);
      if (!mounted) return;
      setState(() { _form = form; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _submit() async {
    final domains = (_form?['domains'] as List? ?? []);
    var totalQuestions = 0;
    for (final d in domains) {
      totalQuestions += ((d['questions'] as List?) ?? []).length;
    }
    if (_answers.length < totalQuestions) {
      setState(() => _error = 'يرجى الإجابة على جميع فقرات التقييم.');
      return;
    }
    setState(() { _submitting = true; _error = null; });
    try {
      final msg = await widget.ref.read(studentRepositoryProvider).submitQaEvaluation(
            campaignId: (widget.evaluation['campaign_id'] as num).toInt(),
            courseId: (widget.evaluation['course_id'] as num).toInt(),
            lecturerId: (widget.evaluation['lecturer_id'] as num).toInt(),
            answers: _answers,
          );
      await widget.ref.read(offlineStatusProvider.notifier).refreshStats();
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: AppColors.secondary),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() { _submitting = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final domains = (_form?['domains'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121218) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44, height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outline.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _form?['title']?.toString() ?? 'استمارة تقييم الجودة',
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.evaluation['course_name']} • ${widget.evaluation['lecturer_name']}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context, false),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, size: 15, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error))),
                  ],
                ),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: domains.length,
                    itemBuilder: (_, dIdx) {
                      final domain = domains[dIdx];
                      final questions = (domain['questions'] as List? ?? [])
                          .map((e) => Map<String, dynamic>.from(e as Map))
                          .toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: [
                                Container(
                                  width: 28, height: 28,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Center(
                                    child: Text('${dIdx + 1}', style: const TextStyle(
                                      color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 12,
                                    )),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    domain['domain_name']?.toString() ?? '',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                        color: AppColors.primary, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...questions.map((q) {
                            final qId = (q['question_id'] as num).toInt();
                            final val = _answers[qId];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: AppDecorations.card(isDark: isDark),
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(q['question_text']?.toString() ?? '',
                                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.5)),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      _ratingBtn(qId, 3, 'أتفق', val, AppColors.secondary),
                                      const SizedBox(width: 6),
                                      _ratingBtn(qId, 2, 'إلى حد ما', val, AppColors.warning),
                                      const SizedBox(width: 6),
                                      _ratingBtn(qId, 1, 'لا أتفق', val, AppColors.error),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 8),
                        ],
                      );
                    },
                  ),
          ),
          if (!_loading)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: ElevatedButton(
                  onPressed: _submitting ? null : _submit,
                  style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
                  child: _submitting
                      ? const SizedBox(width: 22, height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                      : const Text('اعتماد وإرسال التقييم'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _ratingBtn(int qId, int score, String label, int? selected, Color color) {
    final active = selected == score;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _answers[qId] = score),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 42,
          decoration: BoxDecoration(
            color: active ? color.withValues(alpha: 0.18) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: active ? color : Theme.of(context).colorScheme.outline,
              width: active ? 1.5 : 1,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                color: active ? color : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
