import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/providers/offline_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/providers/student_providers.dart';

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
      appBar: AppBar(title: const Text('التكاليف والواجبات')),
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
    Map<String, dynamic> assignment,
  ) async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SubmitAssignmentSheet(
        ref: ref,
        assignment: assignment,
      ),
    );
    if (submitted == true) {
      ref.invalidate(assignmentsProvider);
    }
  }
}

class _AssignmentCard extends StatelessWidget {
  const _AssignmentCard({required this.item, required this.onSubmit});
  final Map<String, dynamic> item;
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

    return Container(
      decoration: AppDecorations.card(isDark: isDark),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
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
                ),
              ),
              const Spacer(),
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
            if ((item['description']?.toString() ?? '').isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                item['description'].toString(),
                style: theme.textTheme.bodySmall,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                Text(
                  'الأسبوع: ${item['week'] ?? '-'}',
                  style: theme.textTheme.labelMedium,
                ),
                Text(
                  'الدرجة: ${item['max_grade'] ?? 0}',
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
            if (subType != 'paper') ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: onSubmit,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 44),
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
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
            ] else ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.description_outlined,
                        size: 16, color: AppColors.info),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'تسليم ورقي باليد لأستاذ المقرر في القاعة',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: AppColors.info),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
  }
}

class _SubmitAssignmentSheet extends StatefulWidget {
  const _SubmitAssignmentSheet({required this.ref, required this.assignment});
  final WidgetRef ref;
  final Map<String, dynamic> assignment;

  @override
  State<_SubmitAssignmentSheet> createState() => _SubmitAssignmentSheetState();
}

class _SubmitAssignmentSheetState extends State<_SubmitAssignmentSheet> {
  final _notesCtrl = TextEditingController();
  String? _filePath;
  String? _fileName;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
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

  Future<void> _submit() async {
    if (_filePath == null || !File(_filePath!).existsSync()) {
      setState(() => _error = 'يرجى تصوير الحل أو اختيار ملف أولاً.');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final msg = await widget.ref
          .read(studentRepositoryProvider)
          .submitAssignment(
            courseId: (widget.assignment['course_id'] as num).toInt(),
            assignmentId: (widget.assignment['id'] as num?)?.toInt(),
            title: widget.assignment['title']?.toString() ?? 'تكليف دراسي',
            notes: _notesCtrl.text,
            filePath: _filePath!,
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
            Text('تسليم: ${widget.assignment['title']}',
                style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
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
              onPressed: _submitting ? null : _submit,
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
