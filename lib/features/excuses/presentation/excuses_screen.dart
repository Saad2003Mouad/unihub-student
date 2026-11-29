import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/providers/offline_provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/domain/student_models.dart';
import '../../student/providers/student_providers.dart';

class ExcusesScreen extends ConsumerWidget {
  const ExcusesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final excusesAsync = ref.watch(excusesProvider);
    final summaryAsync = ref.watch(portalSummaryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('الأعذار الطبية والغيابات')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final courses = summaryAsync.valueOrNull?.registeredCourses ?? [];
          _openNewExcuseSheet(context, ref, courses);
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('تقديم عذر جديد'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(excusesProvider);
          await ref.read(excusesProvider.future);
        },
        child: excusesAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(excusesProvider),
              ),
            ],
          ),
          data: (excuses) {
            if (excuses.isEmpty) {
              return const AppEmptyView(
                title: 'لم تقدم أي أعذار حتى الآن',
                subtitle: 'يمكنك تقديم عذر غياب وإرفاق التقرير الطبي من الزر أدناه.',
                icon: Icons.medical_services_outlined,
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              itemCount: excuses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final ex = excuses[idx];
                final status = (ex['response_status'] as num?)?.toInt() ?? 0;
                final color = status == 1
                    ? AppColors.secondary
                    : (status == 2 ? AppColors.error : AppColors.warning);

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ex['course_name']?.toString() ?? 'المقرر',
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                ex['status_text']?.toString() ?? 'قيد المراجعة',
                                style: TextStyle(
                                  color: color,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'تاريخ الغياب: ${ex['request_date'] ?? ''} • الدكتور: ${ex['lecturer_name'] ?? ''}',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          ex['reason']?.toString() ?? '',
                          style: theme.textTheme.bodyMedium,
                        ),
                        if ((ex['lecturer_comment']?.toString() ?? '').isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'تعليق المراجع: ${ex['lecturer_comment']}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ),
                        ],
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

  Future<void> _openNewExcuseSheet(
    BuildContext context,
    WidgetRef ref,
    List<RegisteredCourse> courses,
  ) async {
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NewExcuseSheet(ref: ref, courses: courses),
    );

    if (created == true) {
      ref.invalidate(excusesProvider);
      ref.invalidate(portalSummaryProvider);
    }
  }
}

class _NewExcuseSheet extends StatefulWidget {
  const _NewExcuseSheet({required this.ref, required this.courses});
  final WidgetRef ref;
  final List<RegisteredCourse> courses;

  @override
  State<_NewExcuseSheet> createState() => _NewExcuseSheetState();
}

class _NewExcuseSheetState extends State<_NewExcuseSheet> {
  final _reasonCtrl = TextEditingController();
  RegisteredCourse? _selectedCourse;
  int? _selectedLecturerId;
  DateTime _selectedDate = DateTime.now();
  String? _filePath;
  String? _fileName;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.courses.isNotEmpty) {
      _selectedCourse = widget.courses.first;
    }
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCamera() async {
    final pic = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (pic != null && mounted) {
      setState(() {
        _filePath = pic.path;
        _fileName = pic.name;
      });
    }
  }

  Future<void> _pickFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf', 'webp'],
    );
    if (res != null && res.files.single.path != null && mounted) {
      setState(() {
        _filePath = res.files.single.path!;
        _fileName = res.files.single.name;
      });
    }
  }

  Future<void> _submit() async {
    if (_selectedCourse == null) {
      setState(() => _error = 'يرجى اختيار المقرر الدراسي.');
      return;
    }
    if (_reasonCtrl.text.trim().length < 5) {
      setState(() => _error = 'يرجى كتابة سبب الغياب بوضوح (5 أحرف فأكثر).');
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final msg = await widget.ref.read(studentRepositoryProvider).submitExcuse(
            courseId: _selectedCourse!.courseId,
            courseName: _selectedCourse!.courseName,
            lecturerId: _selectedLecturerId,
            requestDate: DateFormat('yyyy-MM-dd').format(_selectedDate),
            reason: _reasonCtrl.text.trim(),
            filePath: _filePath,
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
    final lecturers = _selectedCourse?.lecturers ?? const [];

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
            Text('تقديم عذر غياب', style: theme.textTheme.titleLarge),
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
            DropdownButtonFormField<int>(
              initialValue: _selectedCourse?.courseId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'المقرر الدراسي'),
              items: widget.courses
                  .map(
                    (c) => DropdownMenuItem(
                      value: c.courseId,
                      child: Text(c.courseName, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (cid) {
                setState(() {
                  _selectedCourse = widget.courses
                      .where((c) => c.courseId == cid)
                      .firstOrNull;
                  _selectedLecturerId = null;
                });
              },
            ),
            if (lecturers.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _selectedLecturerId,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'أستاذ المقرر (اختياري)'),
                items: lecturers
                    .map(
                      (l) => DropdownMenuItem(
                        value: (l['lecturer_id'] as num?)?.toInt(),
                        child: Text(l['name']?.toString() ?? ''),
                      ),
                    )
                    .toList(),
                onChanged: (lid) => setState(() => _selectedLecturerId = lid),
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _selectedDate,
                  firstDate: DateTime.now().subtract(const Duration(days: 60)),
                  lastDate: DateTime.now().add(const Duration(days: 7)),
                );
                if (picked != null) setState(() => _selectedDate = picked);
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.date_range_rounded),
              label: Text(
                'تاريخ الغياب: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'سبب الغياب *',
                hintText: 'اشرح الظرف الطبي أو العذر بالتفصيل...',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickCamera,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('تصوير التقرير'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickFile,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.attach_file_rounded, size: 18),
                    label: const Text('إرفاق ملف/PDF'),
                  ),
                ),
              ],
            ),
            if (_fileName != null) ...[
              const SizedBox(height: 8),
              Text('المرفق: $_fileName', style: theme.textTheme.bodySmall),
            ],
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
                  : const Text('إرسال العذر للاعتماد'),
            ),
          ],
        ),
      ),
    );
  }
}
