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
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(title: const Text('الأعذار الطبية')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          final courses = summaryAsync.valueOrNull?.registeredCourses ?? [];
          _openNewExcuseSheet(context, ref, courses);
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('تقديم عذر جديد'),
        elevation: 6,
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(excusesProvider);
          await ref.read(excusesProvider.future);
        },
        child: excusesAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 4),
          error: (err, _) => ListView(children: [
            const SizedBox(height: 80),
            AppErrorView(message: err.toString(), onRetry: () => ref.invalidate(excusesProvider)),
          ]),
          data: (excuses) {
            if (excuses.isEmpty) {
              return const AppEmptyView(
                title: 'لم تقدم أي أعذار حتى الآن',
                subtitle: 'يمكنك تقديم عذر غياب وإرفاق التقرير الطبي من الزر أدناه.',
                icon: Icons.medical_services_outlined,
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              itemCount: excuses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, idx) {
                final ex = excuses[idx];
                final status = (ex['response_status'] as num?)?.toInt() ?? 0;
                final color = status == 1
                    ? AppColors.secondary
                    : (status == 2 ? AppColors.error : AppColors.warning);
                final statusLabel = status == 1
                    ? 'مقبول'
                    : (status == 2 ? 'مرفوض' : 'قيد المراجعة');

                return Container(
                  decoration: AppDecorations.card(isDark: isDark),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ex['course_name']?.toString() ?? 'المقرر',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          StatusPill(label: statusLabel, color: color),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, size: 13,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                          const SizedBox(width: 5),
                          Text(
                            ex['request_date']?.toString() ?? '',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(width: 12),
                          Icon(Icons.person_rounded, size: 13,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              ex['lecturer_name']?.toString() ?? '',
                              style: theme.textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.black.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          ex['reason']?.toString() ?? '',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      if ((ex['lecturer_comment']?.toString() ?? '').isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: color.withValues(alpha: 0.2)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.comment_rounded, size: 15, color: color),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  ex['lecturer_comment'].toString(),
                                  style: theme.textTheme.bodySmall?.copyWith(color: color),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
      builder: (_) => _NewExcuseSheet(courses: courses),
    );

    if (created == true) {
      ref.invalidate(excusesProvider);
      ref.invalidate(portalSummaryProvider);
    }
  }
}

class _NewExcuseSheet extends ConsumerStatefulWidget {
  const _NewExcuseSheet({required this.courses});
  final List<RegisteredCourse> courses;

  @override
  ConsumerState<_NewExcuseSheet> createState() => _NewExcuseSheetState();
}

class _NewExcuseSheetState extends ConsumerState<_NewExcuseSheet> {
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
    _initCourseSelection(widget.courses);
  }

  void _initCourseSelection(List<RegisteredCourse> courses) {
    if (_selectedCourse == null && courses.isNotEmpty) {
      _selectedCourse = courses.first;
      _selectedLecturerId = _firstLecturerId(_selectedCourse);
    }
  }

  int? _firstLecturerId(RegisteredCourse? c) {
    if (c == null || c.lecturers.isEmpty) return null;
    return (c.lecturers.first['lecturer_id'] as num?)?.toInt();
  }

  String? _selectedLecturerName(RegisteredCourse? c) {
    if (c == null || _selectedLecturerId == null) return c?.lecturerName;
    final found = c.lecturers
        .where((l) => (l['lecturer_id'] as num?)?.toInt() == _selectedLecturerId)
        .firstOrNull;
    return found?['raw_name']?.toString() ??
        found?['name']?.toString() ??
        c.lecturerName;
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickCamera() async {
    final pic = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 85);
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
    setState(() { _submitting = true; _error = null; });
    try {
      final msg = await ref.read(studentRepositoryProvider).submitExcuse(
            courseId: _selectedCourse!.courseId,
            courseName: _selectedCourse!.courseName,
            lecturerId: _selectedLecturerId,
            lecturerName: _selectedLecturerName(_selectedCourse),
            requestDate: DateFormat('yyyy-MM-dd').format(_selectedDate),
            reason: _reasonCtrl.text.trim(),
            filePath: _filePath,
          );
      await ref.read(offlineStatusProvider.notifier).refreshStats();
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
    final liveCourses =
        ref.watch(portalSummaryProvider).valueOrNull?.registeredCourses ??
            widget.courses;
    _initCourseSelection(liveCourses);
    final lecturers = _selectedCourse?.lecturers ?? const [];
    final validLecturerIds = lecturers
        .map((l) => (l['lecturer_id'] as num?)?.toInt())
        .whereType<int>()
        .toList();
    final dropdownLecturerVal =
        validLecturerIds.contains(_selectedLecturerId)
            ? _selectedLecturerId
            : (validLecturerIds.isNotEmpty ? validLecturerIds.first : null);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF121218) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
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
                  color: theme.colorScheme.outline.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryLight],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.medical_services_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Text('تقديم عذر غياب', style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                )),
              ],
            ),
            const SizedBox(height: 18),
            if (_error != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 16),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_error!, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.error))),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            DropdownButtonFormField<int>(
              initialValue: _selectedCourse?.courseId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'المقرر الدراسي',
                prefixIcon: Icon(Icons.menu_book_rounded),
              ),
              items: liveCourses.map((c) => DropdownMenuItem(
                value: c.courseId,
                child: Text(c.courseName, overflow: TextOverflow.ellipsis),
              )).toList(),
              onChanged: (cid) {
                setState(() {
                  _selectedCourse =
                      liveCourses.where((c) => c.courseId == cid).firstOrNull;
                  _selectedLecturerId = _firstLecturerId(_selectedCourse);
                });
              },
            ),
            const SizedBox(height: 14),
            if (lecturers.isNotEmpty)
              DropdownButtonFormField<int>(
                key: ValueKey('exc_lec_${_selectedCourse?.courseId}'),
                initialValue: dropdownLecturerVal,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'الدكتور المستلم للعذر',
                  prefixIcon: Icon(Icons.person_rounded),
                ),
                items: lecturers.map((l) => DropdownMenuItem(
                  value: (l['lecturer_id'] as num?)?.toInt(),
                  child: Text(
                    l['name']?.toString() ?? 'أستاذ المقرر',
                    overflow: TextOverflow.ellipsis,
                  ),
                )).toList(),
                onChanged: (lid) => setState(() => _selectedLecturerId = lid),
              )
            else if (_selectedCourse != null)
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
                    const Icon(Icons.person_rounded, size: 18, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الدكتور المستلم: ${_selectedCourse!.lecturerName.isNotEmpty ? _selectedCourse!.lecturerName : "أستاذ المقرر (تلقائي)"}',
                        style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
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
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.date_range_rounded),
              label: Text('تاريخ الغياب: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'سبب الغياب *',
                hintText: 'اشرح الظرف الطبي أو العذر بالتفصيل...',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickCamera,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('تصوير التقرير'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickFile,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.attach_file_rounded, size: 18),
                    label: const Text('إرفاق PDF'),
                  ),
                ),
              ],
            ),
            if (_fileName != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.file_present_rounded, size: 16, color: AppColors.secondary),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_fileName!, style: theme.textTheme.bodySmall?.copyWith(color: AppColors.secondary))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 52)),
              child: _submitting
                  ? const SizedBox(width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                  : const Text('إرسال العذر للاعتماد'),
            ),
          ],
        ),
      ),
    );
  }
}
