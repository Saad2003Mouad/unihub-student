import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/offline_provider.dart';
import '../../core/theme/app_theme.dart';
import '../../features/student/domain/student_models.dart';
import '../../features/student/providers/student_providers.dart';

/// نافذة منبثقة احترافية للإجابة على الأسئلة التفاعلية أثناء المحاضرة أو بعد مسح الـ QR.
Future<bool> showInteractiveQuestionsSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String courseName,
  required int timetableId,
  int? sessionId,
  required List<InteractiveQuestion> questions,
}) async {
  if (questions.isEmpty) return false;

  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _InteractiveQuestionsSheet(
      ref: ref,
      courseName: courseName,
      timetableId: timetableId,
      sessionId: sessionId,
      questions: questions,
    ),
  );

  return result == true;
}

class _InteractiveQuestionsSheet extends StatefulWidget {
  const _InteractiveQuestionsSheet({
    required this.ref,
    required this.courseName,
    required this.timetableId,
    required this.sessionId,
    required this.questions,
  });

  final WidgetRef ref;
  final String courseName;
  final int timetableId;
  final int? sessionId;
  final List<InteractiveQuestion> questions;

  @override
  State<_InteractiveQuestionsSheet> createState() =>
      _InteractiveQuestionsSheetState();
}

class _InteractiveQuestionsSheetState extends State<_InteractiveQuestionsSheet> {
  final Map<int, String> _answers = {};
  bool _submitting = false;
  String? _error;

  Future<void> _submit() async {
    if (_answers.isEmpty) {
      setState(() => _error = 'يرجى اختيار إجابة واحدة على الأقل قبل الإرسال.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final msg = await widget.ref
          .read(studentRepositoryProvider)
          .submitLectureAnswers(
            timetableId: widget.timetableId,
            sessionId: widget.sessionId,
            answers: _answers,
          );
      await widget.ref.read(offlineStatusProvider.notifier).refreshStats();
      widget.ref.invalidate(understandingProvider);
      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.secondary,
        ),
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
    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      minChildSize: 0.55,
      builder: (_, controller) => Container(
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
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.quiz_rounded, color: AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('الأسئلة التفاعلية للمحاضرة',
                            style: theme.textTheme.titleLarge),
                        Text(
                          widget.courseName,
                          style: theme.textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (_error != null)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error),
                ),
              ),
            Expanded(
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.all(16),
                itemCount: widget.questions.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, idx) {
                  final q = widget.questions[idx];
                  final isEssay = q.type.toLowerCase() == 'essay' || q.options.isEmpty;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'سؤال ${idx + 1}: ${q.question}',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          if (isEssay)
                            TextField(
                              maxLines: 3,
                              decoration: const InputDecoration(
                                hintText: 'اكتب إجابتك هنا...',
                              ),
                              onChanged: (val) => _answers[q.id] = val,
                            )
                          else
                            ...q.options.map((opt) {
                              final selected = _answers[q.id] == opt;
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(() => _answers[q.id] = opt),
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 11),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.primary.withValues(alpha: 0.15)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : theme.colorScheme.outline,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        selected
                                            ? Icons.radio_button_checked_rounded
                                            : Icons.radio_button_off_rounded,
                                        size: 20,
                                        color: selected
                                            ? AppColors.primary
                                            : theme.textTheme.bodySmall?.color,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          opt,
                                          style: theme.textTheme.bodyMedium?.copyWith(
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(_submitting
                      ? 'جارٍ توثيق الإجابات...'
                      : 'إرسال وتوثيق المشاركة'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
