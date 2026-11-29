import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/interactive_questions_sheet.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/domain/student_models.dart';
import '../../student/providers/student_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(portalSummaryProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        centerTitle: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: AppColors.heroGradient,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset('assets/images/logo.png', width: 34, height: 34),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'بوابة الطالب',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'UniHub Student',
                  style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                ),
              ],
            ),
          ],
        ),
        actions: [
          summaryAsync.maybeWhen(
            data: (summary) {
              final unread = summary.announcements.where((a) => !a.isRead).length;
              return Stack(
                alignment: Alignment.topLeft,
                children: [
                  IconButton(
                    tooltip: 'الإشعارات والتنبيهات',
                    onPressed: () => context.push('/announcements'),
                    icon: const Icon(Icons.notifications_outlined, size: 24),
                  ),
                  if (unread > 0)
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.error.withValues(alpha: 0.5),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: Text(
                          unread > 9 ? '+9' : '$unread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
            orElse: () => IconButton(
              onPressed: () => context.push('/announcements'),
              icon: const Icon(Icons.notifications_outlined, size: 24),
            ),
          ),
          IconButton(
            tooltip: 'الملف الشخصي',
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.person_outline_rounded, size: 24),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(portalSummaryProvider);
          await ref.read(portalSummaryProvider.future);
        },
        child: summaryAsync.when(
          loading: () => const SingleChildScrollView(
            physics: AlwaysScrollableScrollPhysics(),
            child: DashboardShimmerList(itemCount: 4),
          ),
          error: (err, _) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(portalSummaryProvider),
              ),
            ],
          ),
          data: (data) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
            children: [
              _StudentIdentityCard(
                student: data.student,
                stats: data.stats,
                isDark: isDark,
              ),
              const SizedBox(height: 20),
              _QuickShortcutsGrid(isDark: isDark),
              const SizedBox(height: 24),
              SectionHeader(
                title: 'محاضرات اليوم (${data.todayLectures.length})',
                icon: Icons.today_rounded,
                actionLabel: 'الجدول الكامل',
                onAction: () => context.go('/timetable'),
              ),
              const SizedBox(height: 12),
              if (data.todayLectures.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppDecorations.card(isDark: isDark),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.event_available_rounded,
                          color: AppColors.secondary,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'لا توجد محاضرات مجدولة اليوم',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'استغل وقتك في مراجعة المقررات أو تسليم التكاليف.',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...data.todayLectures.map(
                  (lec) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _TodayLectureCard(
                      lecture: lec,
                      isDark: isDark,
                      onScanQr: () => context.push('/qr-scan', extra: lec),
                      onOpenAttachments: () => _showAttachmentsSheet(context, lec),
                      onOpenQuestions: () async {
                        if (lec.statusCode == 2) return;
                        final ok = await showInteractiveQuestionsSheet(
                          context: context,
                          ref: ref,
                          courseName: lec.courseName,
                          timetableId: lec.timetableId,
                          sessionId: lec.sessionId,
                          questions: lec.interactiveQuestions,
                        );
                        if (ok) {
                          ref.invalidate(portalSummaryProvider);
                          ref.invalidate(understandingProvider);
                        }
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              if (data.announcements.isNotEmpty) ...[
                SectionHeader(
                  title: 'أحدث التنبيهات والإعلانات',
                  icon: Icons.campaign_rounded,
                  actionLabel: 'عرض الكل',
                  onAction: () => context.push('/announcements'),
                ),
                const SizedBox(height: 12),
                ...data.announcements.take(3).map(
                      (ann) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _AnnouncementMiniCard(
                          item: ann,
                          isDark: isDark,
                          onTap: () => context.push('/announcements'),
                        ),
                      ),
                    ),
                const SizedBox(height: 18),
              ],
              if (data.registeredCourses.isNotEmpty) ...[
                SectionHeader(
                  title: 'المقررات المسجلة (${data.registeredCourses.length})',
                  icon: Icons.menu_book_rounded,
                  actionLabel: 'الخطة الأكاديمية',
                  onAction: () => context.push('/study-plan'),
                ),
                const SizedBox(height: 12),
                ...data.registeredCourses.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      decoration: AppDecorations.card(isDark: isDark),
                      child: ListTile(
                        leading: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: AppColors.heroGradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Center(
                            child: Text(
                              c.courseCode.isNotEmpty ? c.courseCode : 'CRS',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        title: Text(
                          c.courseName,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        subtitle: Text(
                          '${c.lecturerName} • ${c.creditHours} ساعات معتمدة',
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 13,
                          color: AppColors.darkTextMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showAttachmentsSheet(BuildContext context, TodayLecture lec) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.attach_file_rounded,
                      color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'مرفقات: ${lec.courseName}',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (lec.attachments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('لا توجد مرفقات مرفوعة لهذه المحاضرة.')),
              )
            else
              ...lec.attachments.map(
                (att) => ListTile(
                  leading: const Icon(Icons.insert_drive_file_outlined,
                      color: AppColors.primary),
                  title: Text(att.title,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () async {
                    final uri = Uri.tryParse(att.url);
                    if (uri != null &&
                        (uri.scheme == 'http' || uri.scheme == 'https')) {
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

/// بطاقة هوية الطالب الذكية الفاخرة (Smart Digital Student Card)
class _StudentIdentityCard extends StatelessWidget {
  const _StudentIdentityCard({
    required this.student,
    required this.stats,
    required this.isDark,
  });

  final StudentProfile student;
  final AttendanceStats stats;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final rateColor = stats.rate >= 85
        ? AppColors.secondary
        : (stats.rate >= 75 ? AppColors.warning : AppColors.error);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.heroGradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.2),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    student.fullName.isNotEmpty ? student.fullName[0] : 'ط',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(
                          'رقم القيد: ${student.academicNumber}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.9),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: student.academicNumber));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('تم نسخ رقم القيد')),
                            );
                          },
                          child: Icon(
                            Icons.copy_rounded,
                            size: 13,
                            color: Colors.white.withValues(alpha: 0.8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // حلقة نسبة الحضور التفاعلية
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      '${stats.rate.toStringAsFixed(1)}%',
                      style: TextStyle(
                        color: rateColor == AppColors.error
                            ? const Color(0xFFFCA5A5)
                            : (rateColor == AppColors.warning
                                ? const Color(0xFFFDE68A)
                                : Colors.white),
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'نسبة الحضور',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // وسوم المستوى والتخصص والقاعة
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (student.collegeName.isNotEmpty)
                _HeroChip(icon: Icons.account_balance_rounded, label: student.collegeName),
              if (student.levelName.isNotEmpty)
                _HeroChip(icon: Icons.school_rounded, label: student.levelName),
              if (student.groupName.isNotEmpty)
                _HeroChip(icon: Icons.groups_rounded, label: student.groupName),
              if (student.blockName != null && student.blockName!.isNotEmpty)
                _HeroChip(icon: Icons.layers_rounded, label: student.blockName!),
            ],
          ),
          const SizedBox(height: 16),
          // شريط الإحصائيات الأربع
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _MiniStat('حضور', '${stats.attended}', Colors.white),
                Container(width: 1, height: 26, color: Colors.white12),
                _MiniStat('بعذر', '${stats.excused}', const Color(0xFFFDE68A)),
                Container(width: 1, height: 26, color: Colors.white12),
                _MiniStat('غياب', '${stats.absent}', const Color(0xFFFCA5A5)),
                Container(width: 1, height: 26, color: Colors.white12),
                _MiniStat('الجلسات', '${stats.totalSessions}', Colors.white70),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// شبكة الوصول السريع الفاخرة (Quick Action Squircle Tiles)
class _QuickShortcutsGrid extends StatelessWidget {
  const _QuickShortcutsGrid({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final items = [
      ('الحضور', Icons.fact_check_rounded, AppColors.secondary, '/attendance'),
      ('الدرجات', Icons.grade_rounded, AppColors.primary, '/grades'),
      ('الأعذار', Icons.medical_information_rounded, AppColors.warning, '/excuses'),
      ('الاستيعاب', Icons.insights_rounded, AppColors.violet, '/understanding'),
      ('الخطة', Icons.account_tree_rounded, AppColors.info, '/study-plan'),
      ('الجودة', Icons.verified_user_rounded, AppColors.error, '/qa'),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.25,
      ),
      itemCount: items.length,
      itemBuilder: (ctx, idx) {
        final (label, icon, color, route) = items[idx];
        return GestureDetector(
          onTap: () => ctx.push(route),
          child: Container(
            decoration: AppDecorations.card(isDark: isDark),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: Theme.of(ctx).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// بطاقة المحاضرة الجارية أو القادمة اليوم بتصميم هاتف عصري
class _TodayLectureCard extends StatelessWidget {
  const _TodayLectureCard({
    required this.lecture,
    required this.isDark,
    required this.onScanQr,
    required this.onOpenAttachments,
    required this.onOpenQuestions,
  });

  final TodayLecture lecture;
  final bool isDark;
  final VoidCallback onScanQr;
  final VoidCallback onOpenAttachments;
  final VoidCallback onOpenQuestions;

  String _shortTime(String raw) => raw.length >= 5 ? raw.substring(0, 5) : raw;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEnded = lecture.statusCode == 2;
    final isLive = lecture.statusCode == 1 || lecture.statusText == 'ongoing';
    final isAttended = lecture.isAttended;
    final hasQuestions = lecture.interactiveQuestions.isNotEmpty;
    final startShort = _shortTime(lecture.startTime);
    final endShort = _shortTime(lecture.endTime);

    final baseCard = AppDecorations.card(
      isDark: isDark,
      elevated: isLive && !isEnded,
    );
    final cardDecoration = isAttended
        ? baseCard.copyWith(
            border: Border.all(
              color: AppColors.secondary.withValues(alpha: 0.45),
              width: 1.4,
            ),
          )
        : baseCard;

    return Container(
      decoration: cardDecoration,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (isAttended)
                const StatusPill(
                  label: 'تم التحضير ✓',
                  color: AppColors.secondary,
                  icon: Icons.verified_rounded,
                ),
              if (isLive)
                const StatusPill(
                  label: 'الآن مباشر',
                  color: AppColors.secondary,
                  isLive: true,
                )
              else if (isEnded)
                StatusPill(
                  label: 'انتهت المحاضرة',
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                  icon: Icons.event_available_rounded,
                )
              else
                const StatusPill(
                  label: 'مجدولة',
                  color: AppColors.primary,
                  icon: Icons.schedule_rounded,
                ),
              if (startShort.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    endShort.isNotEmpty ? '$startShort - $endShort' : startShort,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : AppColors.lightBorder,
                  ),
                ),
                child: Text(
                  lecture.lectureType,
                  style: theme.textTheme.labelSmall,
                ),
              ),
              if (lecture.courseCode.isNotEmpty)
                Text(
                  lecture.courseCode,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            lecture.courseName,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.person_outline_rounded,
                  size: 16, color: AppColors.darkTextSecondary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  lecture.lecturerName,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.location_on_outlined,
                  size: 16, color: AppColors.darkTextSecondary),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  lecture.classroom,
                  style: theme.textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // منطقة الحالة والعمليات حسب حالة المحاضرة الصارمة
          if (isEnded) ...[
            // بعد انتهاء المحاضرة: يمنع مسح QR والإجابة على الأسئلة وتُتاح المرفقات فقط
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isAttended
                          ? AppColors.secondary.withValues(alpha: 0.14)
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : Colors.black.withValues(alpha: 0.04)),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isAttended
                            ? AppColors.secondary.withValues(alpha: 0.35)
                            : (isDark ? Colors.white12 : AppColors.lightBorder),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isAttended ? Icons.verified_rounded : Icons.lock_clock_rounded,
                          size: 16,
                          color: isAttended
                              ? AppColors.secondary
                              : (isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            isAttended
                                ? 'تم توثيق حضورك • المرفقات متاحة'
                                : 'انتهت المحاضرة • المرفقات متاحة فقط',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isAttended
                                  ? AppColors.secondary
                                  : (isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onOpenAttachments,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.attach_file_rounded, size: 16),
                  label: Text(
                    'المرفقات (${lecture.attachments.length})',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ] else ...[
            if (!isLive) ...[
              // مجدولة ولم تبدأ بعد
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : Colors.black.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? Colors.white12 : AppColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isAttended ? Icons.verified_rounded : Icons.schedule_rounded,
                            size: 16,
                            color: isAttended ? AppColors.secondary : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              isAttended
                                  ? 'تم التحضير مسبقاً ✓'
                                  : 'تبدأ $startShort • لم يحن وقت التحضير',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: isAttended ? AppColors.secondary : null,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: onOpenAttachments,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.attach_file_rounded, size: 16),
                    label: Text(
                      'المرفقات (${lecture.attachments.length})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // المحاضرة جارية الآن
              if (!isAttended)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: onScanQr,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      backgroundColor: AppColors.secondary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                    label: const Text(
                      'مسح رمز الـ QR لتسجيل حضور هذه المحاضرة',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_rounded,
                          color: AppColors.secondary, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'تم تسجيل حضورك في هذه المحاضرة بنجاح ✓',
                        style: TextStyle(
                          color: AppColors.secondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (hasQuestions) ...[
                    if (!isAttended)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.04)
                              : Colors.black.withValues(alpha: 0.04),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? Colors.white12 : AppColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.lock_outline_rounded, size: 14),
                            const SizedBox(width: 5),
                            Text(
                              'الأسئلة (${lecture.interactiveQuestions.length}) بعد مسح QR',
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      )
                    else if (!lecture.hasAnsweredQuestions)
                      ElevatedButton.icon(
                        onPressed: onOpenQuestions,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          backgroundColor: AppColors.violet,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.quiz_rounded, size: 16),
                        label: Text(
                          'إجابة الأسئلة التفاعلية (${lecture.interactiveQuestions.length})',
                          style: const TextStyle(fontSize: 12),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.secondary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.task_alt_rounded,
                                size: 15, color: AppColors.secondary),
                            SizedBox(width: 5),
                            Text(
                              'تم توثيق الأسئلة ✓',
                              style: TextStyle(
                                color: AppColors.secondary,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  OutlinedButton.icon(
                    onPressed: onOpenAttachments,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.attach_file_rounded, size: 16),
                    label: Text(
                      'المرفقات (${lecture.attachments.length})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _AnnouncementMiniCard extends StatelessWidget {
  const _AnnouncementMiniCard({
    required this.item,
    required this.isDark,
    required this.onTap,
  });

  final AnnouncementItem item;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUrgent = item.notificationType == 'urgent' || item.notificationType == 'warning';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: AppDecorations.card(isDark: isDark),
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (isUrgent ? AppColors.error : AppColors.primary)
                    .withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isUrgent ? Icons.warning_amber_rounded : Icons.campaign_rounded,
                color: isUrgent ? AppColors.error : AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.subject,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.message,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              item.date,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
