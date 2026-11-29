import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_widgets.dart';
import '../../student/domain/student_models.dart';
import '../../student/providers/student_providers.dart';

class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  ConsumerState<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  String _search = '';
  String _category = 'all';

  (String, String, Color, IconData) _classify(AnnouncementItem item) {
    final text = '${item.subject} ${item.message}'.toLowerCase();
    if (text.contains('اختبار') || text.contains('كويز') ||
        text.contains('امتحان') || item.notificationType == 'exam') {
      return ('exam', 'اختبار', AppColors.error, Icons.warning_amber_rounded);
    }
    if (text.contains('اعتذار') || text.contains('تأجيل') ||
        text.contains('إلغاء') || item.notificationType == 'apology') {
      return ('apology', 'اعتذار', AppColors.warning, Icons.event_busy_rounded);
    }
    if (text.contains('تكليف') || text.contains('واجب') ||
        item.notificationType == 'assignment') {
      return ('assignment', 'تكليف', AppColors.info, Icons.assignment_outlined);
    }
    return ('general', 'إعلان', AppColors.primary, Icons.campaign_rounded);
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(studentRepositoryProvider).markAnnouncementRead(markAll: true);
      ref.invalidate(announcementsProvider);
      ref.invalidate(portalSummaryProvider);
    } catch (_) {}
  }

  Future<void> _markSingleRead(AnnouncementItem item) async {
    if (item.isRead) return;
    try {
      await ref.read(studentRepositoryProvider).markAnnouncementRead(notificationId: item.id);
      ref.invalidate(announcementsProvider);
      ref.invalidate(portalSummaryProvider);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final annAsync = ref.watch(announcementsProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات والتنبيهات'),
        actions: [
          IconButton(
            tooltip: 'تجربة التنبيه الصوتي',
            onPressed: () => NotificationService.instance.showAlert(
              id: 999999,
              title: 'تنبيه تجريبي — UniHub Student',
              body: 'التنبيهات الصوتية والاهتزاز تعمل بشكل سليم.',
            ),
            icon: const Icon(Icons.volume_up_rounded),
          ),
          IconButton(
            tooltip: 'تحديد الكل كمقروء',
            onPressed: _markAllRead,
            icon: const Icon(Icons.done_all_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(announcementsProvider);
          await ref.read(announcementsProvider.future);
        },
        child: annAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 5),
          error: (err, _) => ListView(children: [
            const SizedBox(height: 80),
            AppErrorView(message: err.toString(), onRetry: () => ref.invalidate(announcementsProvider)),
          ]),
          data: (items) {
            final filtered = items.where((item) {
              final (catKey, _, _, _) = _classify(item);
              if (_category != 'all' && catKey != _category) return false;
              if (_search.trim().isNotEmpty) {
                final q = _search.toLowerCase();
                return item.subject.toLowerCase().contains(q) ||
                    item.message.toLowerCase().contains(q) ||
                    item.sender.toLowerCase().contains(q);
              }
              return true;
            }).toList();

            return Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'ابحث في التنبيهات...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                // Category chips
                SizedBox(
                  height: 46,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _catChip('all', 'الكل (${items.length})', Icons.all_inbox_rounded),
                      const SizedBox(width: 8),
                      _catChip('exam', 'اختبارات', Icons.warning_amber_rounded),
                      const SizedBox(width: 8),
                      _catChip('apology', 'اعتذارات', Icons.event_busy_rounded),
                      const SizedBox(width: 8),
                      _catChip('assignment', 'تكاليف', Icons.assignment_outlined),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                // List
                Expanded(
                  child: filtered.isEmpty
                      ? const AppEmptyView(
                          title: 'لا توجد إشعارات مطابقة',
                          subtitle: 'ستصلك إشعارات الدكاترة هنا مع صوت تنبيه مباشر.',
                          icon: Icons.notifications_none_rounded,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final item = filtered[idx];
                            final (_, catLabel, catColor, catIcon) = _classify(item);
                            return GestureDetector(
                              onTap: () => _markSingleRead(item),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  gradient: isDark
                                      ? LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            catColor.withValues(alpha: item.isRead ? 0.04 : 0.1),
                                            Colors.white.withValues(alpha: 0.03),
                                          ],
                                        )
                                      : LinearGradient(
                                          colors: [
                                            catColor.withValues(alpha: item.isRead ? 0.03 : 0.07),
                                            Colors.white,
                                          ],
                                        ),
                                  border: Border.all(
                                    color: item.isRead
                                        ? (isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.08))
                                        : catColor.withValues(alpha: 0.5),
                                    width: item.isRead ? 1 : 1.5,
                                  ),
                                  boxShadow: item.isRead ? [] : [
                                    BoxShadow(
                                      color: catColor.withValues(alpha: 0.12),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: catColor.withValues(alpha: 0.14),
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(catIcon, size: 13, color: catColor),
                                              const SizedBox(width: 4),
                                              Text(catLabel, style: TextStyle(
                                                color: catColor, fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              )),
                                            ],
                                          ),
                                        ),
                                        if (!item.isRead) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.error,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Text('جديد', style: TextStyle(
                                              color: Colors.white, fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                            )),
                                          ),
                                        ],
                                        const Spacer(),
                                        Text(item.date, style: theme.textTheme.labelSmall),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(item.subject, style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    )),
                                    const SizedBox(height: 5),
                                    Text(item.message, style: theme.textTheme.bodyMedium),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(Icons.person_rounded, size: 13,
                                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                                        const SizedBox(width: 4),
                                        Text(item.sender, style: theme.textTheme.bodySmall),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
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

  Widget _catChip(String value, String label, IconData icon) {
    final selected = _category == value;
    return GestureDetector(
      onTap: () => setState(() => _category = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : Colors.grey.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: selected ? Colors.white : null),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(
              color: selected ? Colors.white : null,
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            )),
          ],
        ),
      ),
    );
  }
}
