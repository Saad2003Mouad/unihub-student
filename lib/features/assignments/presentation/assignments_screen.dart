import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/providers/offline_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/domain/student_models.dart';
import '../../student/providers/student_providers.dart';

String _assignmentTypeLabel(String? type) {
  switch ((type ?? '').toLowerCase()) {
    case 'homework':
      return 'واجب منزلي';
    case 'project':
      return 'مشروع';
    case 'presentation':
      return 'عرض تقديمي';
    case 'quiz':
      return 'اختبار قصير';
    case 'direct':
      return 'تكليف مُرسل مباشرة';
    case 'other':
      return 'نشاط إضافي';
    default:
      return 'تكليف دراسي';
  }
}

String _submissionTypeLabel(String? subType) {
  switch ((subType ?? '').toLowerCase()) {
    case 'paper':
      return 'تسليم ورقي باليد';
    case 'both':
      return 'إلكتروني أو ورقي';
    default:
      return 'رفع إلكتروني';
  }
}

class AssignmentsScreen extends ConsumerStatefulWidget {
  const AssignmentsScreen({super.key});

  @override
  ConsumerState<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends ConsumerState<AssignmentsScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final assignmentsAsync = ref.watch(assignmentsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('التكاليف والواجبات'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: TextButton.icon(
              onPressed: () => _openSubmissionSheet(context, null),
              style: TextButton.styleFrom(
                backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                foregroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.upload_file_rounded, size: 17),
              label: const Text(
                'إرسال تكليف',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(assignmentsProvider);
          await ref.read(assignmentsProvider.future);
        },
        child: assignmentsAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(assignmentsProvider),
              ),
            ],
          ),
          data: (list) {
            final filtered = list.where((a) {
              final hasSub = a['has_submitted'] == true;
              final overdue = a['is_overdue'] == true;
              if (_filter == 'pending') return !hasSub && !overdue;
              if (_filter == 'submitted') return hasSub;
              if (_filter == 'overdue') return overdue && !hasSub;
              return true;
            }).toList();

            return Column(
              children: [
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: [
                      _filterPill('all', 'الكل (${list.length})'),
                      const SizedBox(width: 8),
                      _filterPill('pending', 'مطلوبة'),
                      const SizedBox(width: 8),
                      _filterPill('submitted', 'مُسلّمة'),
                      const SizedBox(width: 8),
                      _filterPill('overdue', 'منتهية'),
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? const AppEmptyView(
                          title: 'لا توجد تكاليف مطابقة',
                          subtitle: 'ستظهر التكاليف الجديدة هنا فور نشرها من الدكتور.',
                          icon: Icons.assignment_turned_in_rounded,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 12),
                          itemBuilder: (_, idx) {
                            final item = filtered[idx];
                            return _AssignmentCard(
                              item: item,
                              onDetails: () => _openDetailsSheet(context, item),
                              onSubmit: () => _openSubmissionSheet(context, item),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _filterPill(String value, String label) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filter = value),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : null,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }

  Future<void> _openSubmissionSheet(
    BuildContext context,
    Map<String, dynamic>? assignment,
  ) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SubmitAssignmentSheet(
        assignment: assignment,
      ),
    );
    if (submitted == true) {
      ref.invalidate(assignmentsProvider);
    }
  }

  Future<void> _openDetailsSheet(
    BuildContext context,
    Map<String, dynamic> assignment,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AssignmentDetailsSheet(
        item: assignment,
        onSubmit: () {
          Navigator.pop(ctx);
          _openSubmissionSheet(context, assignment);
        },
      ),
    );
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({
    required this.item,
    required this.onDetails,
    required this.onSubmit,
  });
  final Map<String, dynamic> item;
  final VoidCallback onDetails;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasSubmitted = item['has_submitted'] == true;
    final isLocalPending = item['status'] == 'local_pending';
    final isOverdue = item['is_overdue'] == true;
    final subType = item['submission_type']?.toString() ?? 'online';
    final sub = item['my_submission'] as Map?;
    final part = item['part']?.toString() ?? '';
    final assignType = _assignmentTypeLabel(item['assignment_type']?.toString());
    final isMandatory = item['is_mandatory'] == true;
    final docName = (sub?['lecturer_name']?.toString() ?? '').isNotEmpty
        ? sub!['lecturer_name'].toString()
        : (item['lecturer_name']?.toString() ?? '');

    final statusColor = isLocalPending
        ? AppColors.warning
        : (hasSubmitted
            ? AppColors.secondary
            : (isOverdue ? AppColors.error : AppColors.warning));
    final statusLabel = isLocalPending
        ? 'محفوظ للمزامنة ⏳'
        : (hasSubmitted
            ? (sub?['is_late'] == true ? 'مُسلّم متأخر' : 'تم التسليم')
            : (isOverdue ? 'انتهى الموعد' : 'بانتظار التسليم'));

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onDetails,
      child: Container(
        decoration: AppDecorations.card(isDark: isDark),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      item['course_name']?.toString() ?? 'المقرر',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                StatusPill(
                  label: statusLabel,
                  color: statusColor,
                  icon: hasSubmitted
                      ? Icons.check_circle_rounded
                      : (isLocalPending
                          ? Icons.sync_rounded
                          : (isOverdue ? Icons.timer_off_rounded : Icons.pending_rounded)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item['title']?.toString() ?? '',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                _MetaTag(assignType, AppColors.primary),
                if (part.isNotEmpty) _MetaTag(part, AppColors.info),
                _MetaTag(_submissionTypeLabel(subType), AppColors.violet),
                if (item['is_free_submission'] != true)
                  _MetaTag(
                    isMandatory ? 'إلزامي' : 'اختياري',
                    isMandatory ? AppColors.error : AppColors.secondary,
                  ),
              ],
            ),
            if ((item['description']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                item['description'].toString(),
                style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if ((item['notes']?.toString() ?? '').isNotEmpty &&
                item['is_free_submission'] != true) ...[
              const SizedBox(height: 6),
              Text(
                'ملاحظات التكليف: ${item['notes']}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: AppColors.warning,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (docName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded,
                      size: 14, color: AppColors.primary),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      hasSubmitted ? 'مُسلّم إلى: $docName' : 'الدكتور: $docName',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                if (item['week'] != null)
                  Text(
                    'الأسبوع: ${item['week']}',
                    style: theme.textTheme.labelMedium,
                  ),
                if (((item['max_grade'] as num?)?.toDouble() ?? 0) > 0)
                  Text(
                    'الدرجة: ${item['max_grade']}',
                    style: theme.textTheme.labelMedium,
                  ),
                if (item['due_date'] != null)
                  Text(
                    'الموعد: ${item['due_date']}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isOverdue && !hasSubmitted ? AppColors.error : null,
                    ),
                  ),
              ],
            ),
            if (sub != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('النتيجة والتقييم:',
                            style: theme.textTheme.labelMedium),
                        Text(
                          sub['grade_display']?.toString() ?? 'قيد المراجعة',
                          style: const TextStyle(
                            color: AppColors.secondary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                    if ((sub['submitted_at']?.toString() ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'وقت التسليم: ${sub['submitted_at']}',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    if ((sub['lecturer_feedback']?.toString() ?? '').isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'ملاحظة الدكتور: ${sub['lecturer_feedback']}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: onDetails,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.info_outline_rounded, size: 17),
                  label: const Text('التفاصيل', style: TextStyle(fontSize: 12.5)),
                ),
                const SizedBox(width: 8),
                if (subType != 'paper')
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onSubmit,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        backgroundColor:
                            hasSubmitted ? AppColors.darkSurfaceElevated : AppColors.primary,
                      ),
                      icon: Icon(
                        hasSubmitted
                            ? Icons.upload_file_rounded
                            : Icons.cloud_upload_rounded,
                        size: 18,
                      ),
                      label: Text(
                        hasSubmitted ? 'تحديث الملف المُسلّم' : 'تسليم الحل الآن',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.info.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.description_outlined,
                              size: 16, color: AppColors.info),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'تسليم ورقي باليد في القاعة',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: AppColors.info),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  const _MetaTag(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _AssignmentDetailsSheet extends StatelessWidget {
  const _AssignmentDetailsSheet({required this.item, required this.onSubmit});
  final Map<String, dynamic> item;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = item['my_submission'] as Map?;
    final subType = item['submission_type']?.toString() ?? 'online';
    final hasSubmitted = item['has_submitted'] == true;
    final fileUrl = sub?['file_url']?.toString() ?? '';

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              item['title']?.toString() ?? 'تفاصيل التكليف',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            Text(
              '${item['course_name'] ?? 'المقرر'} ${(item['course_code']?.toString() ?? '').isNotEmpty ? "(${item['course_code']})" : ""}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.16)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailRow('النوع', _assignmentTypeLabel(item['assignment_type']?.toString())),
                  if ((item['part']?.toString() ?? '').isNotEmpty)
                    _DetailRow('الجزء', item['part'].toString()),
                  _DetailRow('طريقة التسليم', _submissionTypeLabel(subType)),
                  if (item['is_free_submission'] != true)
                    _DetailRow('الإلزامية', item['is_mandatory'] == true ? 'إلزامي' : 'اختياري'),
                  if (item['week'] != null) _DetailRow('الأسبوع', '${item['week']}'),
                  if (((item['max_grade'] as num?)?.toDouble() ?? 0) > 0)
                    _DetailRow('الدرجة العظمى', '${item['max_grade']}'),
                  if (item['due_date'] != null)
                    _DetailRow('آخر موعد للتسليم', item['due_date'].toString()),
                  if ((item['lecturer_name']?.toString() ?? '').isNotEmpty)
                    _DetailRow('الدكتور', item['lecturer_name'].toString()),
                  if ((item['created_at']?.toString() ?? '').isNotEmpty)
                    _DetailRow('تاريخ الإنشاء', item['created_at'].toString()),
                ],
              ),
            ),
            if ((item['description']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 14),
              Text('الوصف والتعليمات',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(
                item['description'].toString(),
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
              ),
            ],
            if ((item['notes']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('ملاحظات إضافية',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                item['notes'].toString(),
                style: theme.textTheme.bodySmall?.copyWith(height: 1.5),
              ),
            ],
            if (sub != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.secondary.withValues(alpha: 0.25)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('بيانات تسليمك',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: AppColors.secondary,
                          fontWeight: FontWeight.w800,
                        )),
                    const SizedBox(height: 8),
                    if ((sub['lecturer_name']?.toString() ?? '').isNotEmpty)
                      _DetailRow('مُرسل إلى', sub['lecturer_name'].toString()),
                    if ((sub['submitted_at']?.toString() ?? '').isNotEmpty)
                      _DetailRow('تاريخ التسليم', sub['submitted_at'].toString()),
                    _DetailRow('النتيجة', sub['grade_display']?.toString() ?? 'قيد المراجعة'),
                    if ((sub['notes']?.toString() ?? '').isNotEmpty)
                      _DetailRow('ملاحظاتك', sub['notes'].toString()),
                    if ((sub['lecturer_feedback']?.toString() ?? '').isNotEmpty)
                      _DetailRow('تعليق الدكتور', sub['lecturer_feedback'].toString()),
                    if (fileUrl.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final uri = Uri.tryParse(fileUrl);
                          if (uri != null) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 17),
                        label: const Text('فتح / تحميل الملف المُسلّم'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            if (subType != 'paper') ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onSubmit,
                icon: Icon(
                  hasSubmitted ? Icons.upload_file_rounded : Icons.cloud_upload_rounded,
                ),
                label: Text(hasSubmitted ? 'تحديث الملف المُسلّم' : 'تسليم الحل الآن'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              '$label:',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Small info chip used inside the submission sheet ──────────────────────────
class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label, this.color});
  final IconData icon;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: c),
      const SizedBox(width: 4),
      Text(label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: c,
          )),
    ]);
  }
}

class _SubmitAssignmentSheet extends ConsumerStatefulWidget {
  const _SubmitAssignmentSheet({this.assignment});
  final Map<String, dynamic>? assignment;

  @override
  ConsumerState<_SubmitAssignmentSheet> createState() =>
      _SubmitAssignmentSheetState();
}

class _SubmitAssignmentSheetState
    extends ConsumerState<_SubmitAssignmentSheet> {
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  int? _selectedCourseId;
  int? _selectedLecturerId;
  String? _filePath;
  String? _fileName;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final a = widget.assignment;
    if (a != null) {
      _selectedCourseId = (a['course_id'] as num?)?.toInt();
      _selectedLecturerId = (a['my_submission']?['lecturer_id'] as num?)?.toInt() ??
          (a['lecturer_id'] as num?)?.toInt();
      _titleCtrl.text = a['title']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _resolveLecturersForCourse(
    int? courseId,
    List<RegisteredCourse> courses,
  ) {
    final map = <int, Map<String, dynamic>>{};

    void addAll(List<Map<String, dynamic>> list) {
      for (final item in list) {
        final id = (item['lecturer_id'] as num?)?.toInt();
        if (id != null && !map.containsKey(id)) {
          map[id] = item;
        }
      }
    }

    final aLecturers = (widget.assignment?['lecturers'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        const <Map<String, dynamic>>[];
    if (courseId == null ||
        courseId == (widget.assignment?['course_id'] as num?)?.toInt()) {
      addAll(aLecturers);
    }

    if (courseId != null) {
      final course = courses.where((c) => c.courseId == courseId).firstOrNull;
      if (course != null) {
        addAll(course.lecturers);
      }
    }

    return map.values.toList();
  }

  Future<void> _pickCamera() async {
    final picker = ImagePicker();
    final photo = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (photo != null && mounted) {
      setState(() {
        _filePath = photo.path;
        _fileName = photo.name;
        _error = null;
      });
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx', 'zip', 'rar'],
    );
    if (result != null && result.files.single.path != null && mounted) {
      setState(() {
        _filePath = result.files.single.path!;
        _fileName = result.files.single.name;
        _error = null;
      });
    }
  }

  Future<void> _submit(
    List<RegisteredCourse> courses,
    List<Map<String, dynamic>> lecturers,
  ) async {
    final courseId = _selectedCourseId ??
        (widget.assignment?['course_id'] as num?)?.toInt();
    if (courseId == null) {
      setState(() => _error = 'يرجى اختيار المقرر الدراسي أولاً.');
      return;
    }

    final title = widget.assignment != null
        ? (widget.assignment!['title']?.toString() ?? 'تكليف دراسي')
        : _titleCtrl.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'يرجى كتابة عنوان التكليف أو الواجب.');
      return;
    }

    if (_filePath == null || !File(_filePath!).existsSync()) {
      setState(() => _error = 'يرجى تصوير الحل أو اختيار ملف أولاً.');
      return;
    }

    final validLecturerIds = lecturers
        .map((l) => (l['lecturer_id'] as num?)?.toInt())
        .whereType<int>()
        .toList();
    final effectiveLecturerId = validLecturerIds.contains(_selectedLecturerId)
        ? _selectedLecturerId
        : (validLecturerIds.isNotEmpty ? validLecturerIds.first : _selectedLecturerId);

    String? lecturerName;
    if (effectiveLecturerId != null) {
      final matched = lecturers
          .where((l) => (l['lecturer_id'] as num?)?.toInt() == effectiveLecturerId)
          .firstOrNull;
      lecturerName = matched?['raw_name']?.toString() ??
          matched?['name']?.toString();
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final courseName = courses
              .where((c) => c.courseId == courseId)
              .firstOrNull
              ?.courseName ??
          widget.assignment?['course_name']?.toString();
      final subId = widget.assignment?['is_free_submission'] == true
          ? ((widget.assignment?['submission_id'] as num?)?.toInt() ??
              (widget.assignment?['my_submission']?['submission_id'] as num?)?.toInt())
          : null;

      final msg = await ref
          .read(studentRepositoryProvider)
          .submitAssignment(
            courseId: courseId,
            courseName: courseName,
            assignmentId: (widget.assignment?['id'] as num?)?.toInt(),
            submissionId: subId,
            lecturerId: effectiveLecturerId,
            lecturerName: lecturerName,
            title: title,
            notes: _notesCtrl.text,
            filePath: _filePath!,
          );

      await ref.read(offlineStatusProvider.notifier).refreshStats();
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
    final summaryAsync = ref.watch(portalSummaryProvider);
    final summaryCourses = summaryAsync.valueOrNull?.registeredCourses ??
        const <RegisteredCourse>[];

    // احتياطي: إذا لم تكتمل المقررات في ملخص البوابة، نستخرجها من قائمة التكاليف المحملة
    final fallbackFromAssignments = <RegisteredCourse>[];
    if (summaryCourses.isEmpty) {
      final items = ref.watch(assignmentsProvider).valueOrNull ?? const [];
      final seen = <int>{};
      for (final a in items) {
        final cid = (a['course_id'] as num?)?.toInt();
        if (cid == null || seen.contains(cid)) continue;
        seen.add(cid);
        final lecs = (a['lecturers'] as List?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList() ??
            const <Map<String, dynamic>>[];
        fallbackFromAssignments.add(RegisteredCourse(
          courseId: cid,
          courseName: a['course_name']?.toString() ?? 'المقرر',
          courseCode: a['course_code']?.toString() ?? '',
          creditHours: 0,
          lecturerName: a['lecturer_name']?.toString() ?? 'أستاذ المقرر',
          lecturers: lecs,
        ));
      }
    }
    final courses =
        summaryCourses.isNotEmpty ? summaryCourses : fallbackFromAssignments;

    if (_selectedCourseId == null && courses.isNotEmpty) {
      _selectedCourseId = courses.first.courseId;
    }

    final lecturers = _resolveLecturersForCourse(_selectedCourseId, courses);
    final validLecturerIds = lecturers
        .map((l) => (l['lecturer_id'] as num?)?.toInt())
        .whereType<int>()
        .toList();
    final dropdownLecturerVal =
        validLecturerIds.contains(_selectedLecturerId)
            ? _selectedLecturerId
            : (validLecturerIds.isNotEmpty ? validLecturerIds.first : null);
    final fallbackCourseLecturer = courses
        .where((c) => c.courseId == _selectedCourseId)
        .firstOrNull
        ?.lecturerName ??
        widget.assignment?['lecturer_name']?.toString();

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
          18, 14, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.assignment != null
                  ? 'تسليم: ${widget.assignment!['title']}'
                  : 'تسليم تكليف أو واجب للدكتور',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            // ── Assignment info panel (full untruncated info) ─────────────
            if (widget.assignment != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Course name & type badges
                    if ((widget.assignment!['course_name']?.toString() ?? '').isNotEmpty)
                      Row(children: [
                        const Icon(Icons.menu_book_rounded,
                            size: 15, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            widget.assignment!['course_name'].toString(),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12.5,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ]),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        _MetaTag(
                          _assignmentTypeLabel(
                              widget.assignment!['assignment_type']?.toString()),
                          AppColors.primary,
                        ),
                        if ((widget.assignment!['part']?.toString() ?? '').isNotEmpty)
                          _MetaTag(widget.assignment!['part'].toString(), AppColors.info),
                        _MetaTag(
                          _submissionTypeLabel(
                              widget.assignment!['submission_type']?.toString()),
                          AppColors.violet,
                        ),
                      ],
                    ),
                    if ((widget.assignment!['description']?.toString() ?? '').isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        widget.assignment!['description'].toString(),
                        style: const TextStyle(fontSize: 12.5, height: 1.5),
                      ),
                    ],
                    if ((widget.assignment!['notes']?.toString() ?? '').isNotEmpty &&
                        widget.assignment!['is_free_submission'] != true) ...[
                      const SizedBox(height: 6),
                      Text(
                        'ملاحظات الدكتور: ${widget.assignment!['notes']}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.warning),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      children: [
                        if (widget.assignment!['week'] != null)
                          _InfoChip(
                            icon: Icons.calendar_view_week_rounded,
                            label: 'الأسبوع ${widget.assignment!['week']}',
                          ),
                        if (((widget.assignment!['max_grade'] as num?)?.toDouble() ?? 0) > 0)
                          _InfoChip(
                            icon: Icons.grade_rounded,
                            label: 'الدرجة: ${widget.assignment!['max_grade']}',
                          ),
                        if (widget.assignment!['due_date'] != null)
                          _InfoChip(
                            icon: Icons.event_rounded,
                            label: 'الموعد: ${widget.assignment!['due_date']}',
                            color: widget.assignment!['is_overdue'] == true
                                ? AppColors.error
                                : null,
                          ),
                      ],
                    ),
                    if (widget.assignment!['has_submitted'] == true) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 15, color: AppColors.secondary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'تم التسليم مسبقاً — سيُستبدل بالملف الجديد',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.secondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(_error!,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: AppColors.error)),
              ),
              const SizedBox(height: 10),
            ],
            if (widget.assignment == null) ...[
              if (summaryAsync.isLoading && courses.isEmpty) ...[
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    SizedBox(width: 8),
                    Text('جارٍ تحميل المقررات والدكاترة...'),
                  ]),
                ),
                const SizedBox(height: 8),
              ] else if (courses.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  key: ValueKey('assign_course_${courses.length}_${_selectedCourseId != null}'),
                  initialValue: _selectedCourseId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'المقرر الدراسي *',
                    prefixIcon: Icon(Icons.menu_book_rounded),
                  ),
                  items: courses
                      .map((c) => DropdownMenuItem(
                            value: c.courseId,
                            child: Text(
                                c.courseCode.isNotEmpty
                                    ? '${c.courseName} (${c.courseCode})'
                                    : c.courseName,
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (cid) {
                    setState(() {
                      _selectedCourseId = cid;
                      _selectedLecturerId = null;
                    });
                  },
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'عنوان التكليف أو الواجب *',
                  hintText: 'مثال: حل تمارين الأسبوع الثالث',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (lecturers.isNotEmpty) ...[
              DropdownButtonFormField<int>(
                key: ValueKey('assign_lec_${_selectedCourseId}_${widget.assignment?['id']}'),
                initialValue: dropdownLecturerVal,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'الدكتور المستلم للتكليف',
                  prefixIcon: Icon(Icons.person_rounded),
                ),
                items: lecturers
                    .map((l) => DropdownMenuItem(
                          value: (l['lecturer_id'] as num?)?.toInt(),
                          child: Text(
                            l['name']?.toString() ?? 'أستاذ المقرر',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (lid) => setState(() => _selectedLecturerId = lid),
              ),
              const SizedBox(height: 12),
            ] else if ((fallbackCourseLecturer ?? '').isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.person_rounded,
                        size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الدكتور المستلم: $fallbackCourseLecturer',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickCamera,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('تصوير بالكاميرا'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickFile,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.attach_file_rounded),
                    label: const Text('اختيار ملف'),
                  ),
                ),
              ],
            ),
            if (_fileName != null) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.insert_drive_file_rounded,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _fileName!,
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _filePath = null;
                        _fileName = null;
                      }),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'ملاحظات للدكتور (اختياري)',
                hintText: 'اكتب أي توضيح إضافي مع التكليف...',
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _submitting ? null : () => _submit(courses, lecturers),
              child: _submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.2, color: Colors.white),
                    )
                  : const Text('رفع وإرسال التكليف'),
            ),
          ],
        ),
      ),
    );
  }
}
