import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/domain/student_models.dart';
import '../../student/providers/student_providers.dart';

class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});

  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  String _selectedDay = 'الكل';

  static const _arabicWeekDays = [
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
  ];

  String get _todayArabicName => _arabicWeekDays[DateTime.now().weekday % 7];

  @override
  void initState() {
    super.initState();
    _selectedDay = _todayArabicName;
  }

  @override
  Widget build(BuildContext context) {
    final timetableAsync = ref.watch(timetableProvider);
    final summaryAsync = ref.watch(portalSummaryProvider);
    final todayLectures = summaryAsync.valueOrNull?.todayLectures ?? const <TodayLecture>[];
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الجدول الدراسي الأسبوعي'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(timetableProvider);
          ref.invalidate(portalSummaryProvider);
          await ref.read(timetableProvider.future);
        },
        child: timetableAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 5),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(timetableProvider),
              ),
            ],
          ),
          data: (daysList) {
            final dayNames = [
              'الكل',
              ...daysList.map((d) => d['day']?.toString() ?? ''),
            ].where((s) => s.isNotEmpty).toList();

            if (!dayNames.contains(_selectedDay)) {
              _selectedDay = 'الكل';
            }

            final filteredDays = _selectedDay == 'الكل'
                ? daysList.where((d) => ((d['slots'] as List?) ?? []).isNotEmpty).toList()
                : daysList.where((d) => d['day'] == _selectedDay).toList();

            return Column(
              children: [
                // شريط الأيام الأفقي المنزلق بتصميم حبات اللؤلؤ العصرية
                Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: dayNames.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final day = dayNames[idx];
                      final selected = _selectedDay == day;

                      return GestureDetector(
                        onTap: () => setState(() => _selectedDay = day),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : (isDark
                                    ? AppColors.darkSurface
                                    : AppColors.lightSurface),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : AppColors.lightBorder),
                              width: 1.1,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary.withValues(alpha: 0.35),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              day,
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : (isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary),
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w900
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: filteredDays.isEmpty ||
                          filteredDays.every(
                              (d) => ((d['slots'] as List?) ?? []).isEmpty)
                      ? const AppEmptyView(
                          title: 'لا توجد محاضرات مجدولة لهذا اليوم',
                          subtitle: 'اختر يوماً آخر أو استعرض كامل الأسبوع.',
                          icon: Icons.event_busy_rounded,
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                          itemCount: filteredDays.length,
                          itemBuilder: (_, dIdx) {
                            final dayGroup = filteredDays[dIdx];
                            final dayTitle = dayGroup['day']?.toString() ?? '';
                            final slots = (dayGroup['slots'] as List? ?? [])
                                .map((e) => Map<String, dynamic>.from(e as Map))
                                .toList();

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_selectedDay == 'الكل') ...[
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10, horizontal: 4),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 4,
                                          height: 18,
                                          decoration: BoxDecoration(
                                            color: AppColors.primary,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          dayTitle,
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                ...slots.map(
                                  (slot) {
                                    final ttId = (slot['timetable_id'] as num?)?.toInt();
                                    final isToday = dayTitle == _todayArabicName;
                                    final matchedToday = isToday && ttId != null
                                        ? todayLectures.where((t) => t.timetableId == ttId).firstOrNull
                                        : null;
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: _TimetableSlotCard(
                                        slot: slot,
                                        isDark: isDark,
                                        isToday: isToday,
                                        todayLecture: matchedToday,
                                      ),
                                    );
                                  },
                                ),
                              ],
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
}

class _TimetableSlotCard extends StatelessWidget {
  const _TimetableSlotCard({
    required this.slot,
    required this.isDark,
    this.isToday = false,
    this.todayLecture,
  });
  final Map<String, dynamic> slot;
  final bool isDark;
  final bool isToday;
  final TodayLecture? todayLecture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = _shortTime(slot['start_time']?.toString() ?? '');
    final end = _shortTime(slot['end_time']?.toString() ?? '');
    final type = slot['lecture_type']?.toString() ?? 'نظري';
    final isAttended = todayLecture?.isAttended == true;
    final statusCode = todayLecture?.statusCode ?? _inferTimeStatus(start, end);

    final color = isAttended
        ? AppColors.secondary
        : (type.contains('عملي')
            ? AppColors.secondary
            : (type.contains('سريري') ? AppColors.violet : AppColors.primary));

    return Container(
      decoration: AppDecorations.card(isDark: isDark, elevated: isToday && statusCode == 1),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 5,
              decoration: BoxDecoration(
                color: color,
                borderRadius: const BorderRadius.horizontal(
                  right: Radius.circular(22),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule_rounded,
                                  size: 13, color: color),
                              const SizedBox(width: 5),
                              Text(
                                '$start - $end',
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : AppColors.lightBorder,
                            ),
                          ),
                          child: Text(type, style: theme.textTheme.labelSmall),
                        ),
                        const Spacer(),
                        if ((slot['course_code']?.toString() ?? '').isNotEmpty)
                          Text(
                            slot['course_code'].toString(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      slot['course_name']?.toString() ?? '',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.person_outline_rounded,
                            size: 15, color: AppColors.darkTextSecondary),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            slot['lecturer_name']?.toString() ?? 'محاضر المقرر',
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Icon(Icons.location_on_outlined,
                            size: 15, color: AppColors.darkTextSecondary),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            [
                              slot['building_name']?.toString(),
                              slot['classroom_name']?.toString(),
                            ].where((s) => s != null && s.isNotEmpty).join(' • '),
                            style: theme.textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (isToday) ...[
                      const SizedBox(height: 12),
                      if (isAttended)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.secondary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.secondary.withValues(alpha: 0.35),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.verified_rounded,
                                  size: 16, color: AppColors.secondary),
                              SizedBox(width: 6),
                              Text(
                                'تم التحضير في هذه المحاضرة اليوم ✓',
                                style: TextStyle(
                                  color: AppColors.secondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (statusCode == 1)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => context.push(
                              '/qr-scan',
                              extra: todayLecture ?? _buildFallbackTodayLecture(),
                            ),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 40),
                              backgroundColor: AppColors.secondary,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(Icons.qr_code_scanner_rounded, size: 17),
                            label: const Text(
                              'جارية الآن • مسح رمز الـ QR للتحضير',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                            ),
                          ),
                        )
                      else if (statusCode == 0)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.05)
                                : Colors.black.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.schedule_rounded,
                                  size: 14, color: AppColors.darkTextSecondary),
                              const SizedBox(width: 6),
                              Text(
                                'تبدأ $start • لم يحن وقت التحضير بعد',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withValues(alpha: 0.04)
                                : Colors.black.withValues(alpha: 0.03),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Text(
                              'انتهت المحاضرة • المرفقات متاحة فقط',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      if (todayLecture != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            onPressed: () => _showSlotAttachments(context, todayLecture!),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 36),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.attach_file_rounded, size: 15),
                            label: Text(
                              'مرفقات المحاضرة (${todayLecture!.attachments.length})',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _inferTimeStatus(String start, String end) {
    if (start.length < 5 || end.length < 5) return 0;
    final now = DateTime.now();
    final nowHm = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    if (nowHm.compareTo(start) < 0) return 0;
    if (nowHm.compareTo(end) > 0) return 2;
    return 1;
  }

  TodayLecture _buildFallbackTodayLecture() => TodayLecture(
        timetableId: (slot['timetable_id'] as num?)?.toInt() ?? 0,
        courseId: (slot['course_id'] as num?)?.toInt() ?? 0,
        courseName: slot['course_name']?.toString() ?? '',
        courseCode: slot['course_code']?.toString() ?? '',
        lecturerName: slot['lecturer_name']?.toString() ?? 'محاضر المقرر',
        classroom: slot['classroom_name']?.toString() ?? '',
        startTime: slot['start_time']?.toString() ?? '',
        endTime: slot['end_time']?.toString() ?? '',
        lectureType: slot['lecture_type']?.toString() ?? 'نظري',
        statusCode: 1,
        statusText: 'جارية الآن',
        isAttended: false,
        hasAnsweredQuestions: false,
      );

  String _shortTime(String s) => s.length >= 5 ? s.substring(0, 5) : s;

  void _showSlotAttachments(BuildContext context, TodayLecture lec) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'مرفقات: ${lec.courseName}',
              style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            if (lec.attachments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: Text('لا توجد مرفقات مرفوعة لهذه المحاضرة.')),
              )
            else
              ...lec.attachments.map(
                (att) => ListTile(
                  leading: const Icon(Icons.insert_drive_file_outlined, color: AppColors.primary),
                  title: Text(att.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () async {
                    final uri = Uri.tryParse(att.url);
                    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
