import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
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

  @override
  void initState() {
    super.initState();
    final todayIdx = DateTime.now().weekday % 7;
    _selectedDay = _arabicWeekDays[todayIdx];
  }

  @override
  Widget build(BuildContext context) {
    final timetableAsync = ref.watch(timetableProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الجدول الدراسي الأسبوعي'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(timetableProvider);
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
                                  (slot) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _TimetableSlotCard(
                                      slot: slot,
                                      isDark: isDark,
                                    ),
                                  ),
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
  const _TimetableSlotCard({required this.slot, required this.isDark});
  final Map<String, dynamic> slot;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final start = _shortTime(slot['start_time']?.toString() ?? '');
    final end = _shortTime(slot['end_time']?.toString() ?? '');
    final type = slot['lecture_type']?.toString() ?? 'نظري';

    final color = type.contains('عملي')
        ? AppColors.secondary
        : (type.contains('سريري') ? AppColors.violet : AppColors.primary);

    return Container(
      decoration: AppDecorations.card(isDark: isDark),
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
                        Text(
                          slot['lecturer_name']?.toString() ?? 'محاضر المقرر',
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(width: 14),
                        const Icon(Icons.location_on_outlined,
                            size: 15, color: AppColors.darkTextSecondary),
                        const SizedBox(width: 5),
                        Text(
                          [
                            slot['building_name']?.toString(),
                            slot['classroom_name']?.toString(),
                          ].where((s) => s != null && s.isNotEmpty).join(' • '),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortTime(String s) => s.length >= 5 ? s.substring(0, 5) : s;
}
