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
  ConsumerState<AnnouncementsScreen> createState() =>
      _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  String _search = '';
  String _category = 'all';

  (String, String, Color, IconData) _classify(AnnouncementItem item) {
    final text = '${item.subject} ${item.message}'.toLowerCase();
    if (text.contains('اختبار') ||
        text.contains('كويز') ||
        text.contains('امتحان') ||
        item.notificationType == 'exam') {
      return ('exam', 'اختبار', AppColors.error, Icons.warning_amber_rounded);
    }
    if (text.contains('اعتذار') ||
        text.contains('تأجيل') ||
        text.contains('إلغاء') ||
        item.notificationType == 'apology') {
      return ('apology', 'اعتذار', AppColors.warning, Icons.event_busy_rounded);
    }
    if (text.contains('تكليف') ||
        text.contains('واجب') ||
        item.notificationType == 'assignment') {
      return (
        'assignment',
        'تكليف',
        AppColors.info,
        Icons.assignment_outlined
      );
    }
    return ('general', 'إعلان', AppColors.primary, Icons.campaign_rounded);
  }

  Future<void> _markAllRead() async {
    try {
      await ref
          .read(studentRepositoryProvider)
          .markAnnouncementRead(markAll: true);
      ref.invalidate(announcementsProvider);
      ref.invalidate(portalSummaryProvider);
    } catch (_) {}
  }

  Future<void> _markSingleRead(AnnouncementItem item) async {
    if (item.isRead) return;
    try {
      await ref
          .read(studentRepositoryProvider)
          .markAnnouncementRead(notificationId: item.id);
      ref.invalidate(announcementsProvider);
      ref.invalidate(portalSummaryProvider);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final annAsync = ref.watch(announcementsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات والتنبيهات'),
        actions: [
          IconButton(
            tooltip: 'تجربة التنبيه الصوتي',
            onPressed: () => NotificationService.instance.showAlert(
              id: 999999,
              title: 'تنبيه تجريبي — يونيهاب طالب',
              body: 'التنبيهات الصوتية والاهتزاز تعمل بشكل سليم على جهازك.',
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
        onRefresh: () async {
          ref.invalidate(announcementsProvider);
          await ref.read(announcementsProvider.future);
        },
        child: annAsync.when(
          loading: () => const DashboardShimmerList(itemCount: 5),
          error: (err, _) => ListView(
            children: [
              const SizedBox(height: 80),
              AppErrorView(
                message: err.toString(),
                onRetry: () => ref.invalidate(announcementsProvider),
              ),
            ],
          ),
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'ابحث في التنبيهات أو اسم الدكتور...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      _catChip('all', 'الكل (${items.length})'),
                      const SizedBox(width: 8),
                      _catChip('exam', 'اختبارات'),
                      const SizedBox(width: 8),
                      _catChip('apology', 'اعتذارات'),
                      const SizedBox(width: 8),
                      _catChip('assignment', 'تكاليف'),
                    ],
                  ),
                ),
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
                            final (_, catLabel, catColor, catIcon) =
                                _classify(item);
                            return Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                                side: BorderSide(
                                  color: item.isRead
                                      ? theme.colorScheme.outline
                                      : AppColors.primary.withValues(alpha: 0.5),
                                  width: item.isRead ? 1 : 1.4,
                                ),
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => _markSingleRead(item),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: catColor
                                                  .withValues(alpha: 0.14),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(catIcon,
                                                    size: 13, color: catColor),
                                                const SizedBox(width: 4),
                                                Text(
                                                  catLabel,
                                                  style: TextStyle(
                                                    color: catColor,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (!item.isRead) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 7,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: AppColors.error,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: const Text(
                                                'جديد',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                          const Spacer(),
                                          Text(item.date,
                                              style: theme.textTheme.labelSmall),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Text(item.subject,
                                          style: theme.textTheme.titleMedium),
                                      const SizedBox(height: 4),
                                      Text(item.message,
                                          style: theme.textTheme.bodyMedium),
                                      const SizedBox(height: 8),
                                      Text(
                                        'المرسل: ${item.sender}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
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

  Widget _catChip(String value, String label) {
    final selected = _category == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _category = value),
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: selected ? Colors.white : null,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }
}
