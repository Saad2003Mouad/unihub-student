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

    return Scaffold(
      appBar: AppBar(title: const Text('تقييم الجودة الأكاديمية')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(qaPendingProvider);
          await ref.read(qaPendingProvider.future);
        },
        child: qaAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(qaPendingProvider),
              ),
            ],
          ),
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

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 3),
                              decoration: BoxDecoration(
                                color: (canEval
                                        ? AppColors.secondary
                                        : AppColors.error)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                canEval ? 'متاح للتقييم' : 'غير مؤهل',
                                style: TextStyle(
                                  color: canEval
                                      ? AppColors.secondary
                                      : AppColors.error,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              item['lecture_type']?.toString() ?? '',
                              style: theme.textTheme.labelMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(item['course_name']?.toString() ?? '',
                            style: theme.textTheme.titleLarge),
                        const SizedBox(height: 4),
                        Text('المحاضر: ${item['lecturer_name'] ?? ''}',
                            style: theme.textTheme.bodySmall),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('نسبة حضورك مع المحاضر',
                                style: theme.textTheme.labelMedium),
                            Text(
                              '$att% (المطلوب ${item['required_attendance']}%)',
                              style: TextStyle(
                                color: eligible
                                    ? AppColors.secondary
                                    : AppColors.error,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: (att / 100).clamp(0.0, 1.0),
                            minHeight: 7,
                            valueColor: AlwaysStoppedAnimation(
                              eligible ? AppColors.secondary : AppColors.error,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (canEval)
                          ElevatedButton.icon(
                            onPressed: () => _openFormSheet(context, ref, item),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 44),
                            ),
                            icon: const Icon(Icons.rate_review_rounded, size: 18),
                            label: const Text('بدء استمارة التقييم'),
                          )
                        else if (item['rejection_reason'] != null)
                          Text(
                            item['rejection_reason'].toString(),
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: AppColors.error),
                          ),
                      ],
                    ),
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
      setState(() {
        _form = form;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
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

    setState(() {
      _submitting = true;
      _error = null;
    });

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
      setState(() {
        _submitting = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final domains = (_form?['domains'] as List? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outline,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _form?['title']?.toString() ?? 'استمارة تقييم الجودة',
                        style: theme.textTheme.titleLarge,
                      ),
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
              child: Text(_error!,
                  style:
                      theme.textTheme.bodySmall?.copyWith(color: AppColors.error)),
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
                          Text(
                            '${dIdx + 1}. ${domain['domain_name'] ?? ''}',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(color: AppColors.primary),
                          ),
                          const SizedBox(height: 8),
                          ...questions.map((q) {
                            final qId = (q['question_id'] as num).toInt();
                            final val = _answers[qId];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(q['question_text']?.toString() ?? '',
                                        style: theme.textTheme.bodyMedium),
                                    const SizedBox(height: 10),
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
                  child: _submitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.2, color: Colors.white),
                        )
                      : const Text('اعتماد وإرسال التقييم'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _ratingBtn(
      int qId, int score, String label, int? selected, Color color) {
    final active = selected == score;
    return Expanded(
      child: OutlinedButton(
        onPressed: () => setState(() => _answers[qId] = score),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 38),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          backgroundColor: active ? color.withValues(alpha: 0.16) : null,
          side: BorderSide(
            color: active ? color : Theme.of(context).colorScheme.outline,
            width: active ? 1.5 : 1,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active ? color : null,
          ),
        ),
      ),
    );
  }
}
