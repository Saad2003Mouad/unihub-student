import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/offline_provider.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_theme.dart';
import '../../features/student/providers/student_providers.dart';

/// الإطار الرئيسي للتطبيق بشريط تنقل سفلي عائم (Floating Luxury Glass Dock)
/// مع شارة حالة الأوفلاين الذكية والمزامنة التلقائية فور عودة الاتصال.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.navigationShell});
  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  Timer? _notificationPollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NotificationService.instance.requestPermissions();

    NotificationService.instance.onNotificationTap = (payload) {
      if (!mounted) return;
      if (payload == 'assignments') {
        widget.navigationShell.goBranch(2);
      } else {
        context.push('/announcements');
      }
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(offlineStatusProvider.notifier).onDataSynced =
          _onConnectivityRestored;
    });

    _notificationPollTimer = Timer.periodic(
      const Duration(seconds: 45),
      (_) => _syncAnnouncementsQuietly(),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onConnectivityRestored();
    }
  }

  Future<void> _onConnectivityRestored() async {
    try {
      await ref.read(authProvider.notifier).refreshSessionWhenOnline();
      await ref.read(offlineStatusProvider.notifier).syncNow();
      _invalidateAllDataProviders();
    } catch (_) {}
  }

  void _invalidateAllDataProviders() {
    ref.invalidate(portalSummaryProvider);
    ref.invalidate(timetableProvider);
    ref.invalidate(attendanceProvider);
    ref.invalidate(gradesProvider);
    ref.invalidate(assignmentsProvider);
    ref.invalidate(excusesProvider);
    ref.invalidate(announcementsProvider);
    ref.invalidate(studyPlanProvider);
    ref.invalidate(understandingProvider);
    ref.invalidate(qaPendingProvider);
  }

  Future<void> _syncAnnouncementsQuietly() async {
    if (!ref.read(offlineStatusProvider).isOnline) return;
    try {
      await ref.read(studentRepositoryProvider).getAnnouncements();
      ref.invalidate(announcementsProvider);
    } catch (_) {}
  }

  @override
  void dispose() {
    _notificationPollTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onTabSelected(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentIndex = widget.navigationShell.currentIndex;
    final offlineStatus = ref.watch(offlineStatusProvider);
    final showBanner = !offlineStatus.isOnline ||
        offlineStatus.pendingCount > 0 ||
        offlineStatus.isSyncing;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          widget.navigationShell,
          if (showBanner)
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 16,
              right: 16,
              child: _FloatingOfflineBanner(
                status: offlineStatus,
                onSyncTap: _onConnectivityRestored,
              ),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Container(
            height: 70,
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF10192F).withValues(alpha: 0.94)
                  : Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : AppColors.lightBorder,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.45)
                      : const Color(0xFF64748B).withValues(alpha: 0.16),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavDockItem(
                  label: 'الرئيسية',
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  selected: currentIndex == 0,
                  onTap: () => _onTabSelected(0),
                  isDark: isDark,
                ),
                _NavDockItem(
                  label: 'الجدول',
                  icon: Icons.calendar_today_outlined,
                  activeIcon: Icons.calendar_today_rounded,
                  selected: currentIndex == 1,
                  onTap: () => _onTabSelected(1),
                  isDark: isDark,
                ),
                _FloatingCenterScanButton(
                  onTap: () => context.push('/qr-scan'),
                ),
                _NavDockItem(
                  label: 'التكاليف',
                  icon: Icons.assignment_outlined,
                  activeIcon: Icons.assignment_rounded,
                  selected: currentIndex == 2,
                  onTap: () => _onTabSelected(2),
                  badgeCount: offlineStatus.pendingCount,
                  isDark: isDark,
                ),
                _NavDockItem(
                  label: 'المزيد',
                  icon: Icons.grid_view_outlined,
                  activeIcon: Icons.grid_view_rounded,
                  selected: currentIndex == 3,
                  onTap: () => _onTabSelected(3),
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingCenterScanButton extends StatelessWidget {
  const _FloatingCenterScanButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: AppColors.heroGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.45),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: const Icon(
          Icons.qr_code_scanner_rounded,
          color: Colors.white,
          size: 26,
        ),
      ),
    );
  }
}

class _NavDockItem extends StatelessWidget {
  const _NavDockItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
    required this.isDark,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  selected ? activeIcon : icon,
                  size: 22,
                  color: selected
                      ? AppColors.primary
                      : (isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary),
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: -4,
                    right: -7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.warning,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.black,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: selected
                    ? AppColors.primary
                    : (isDark
                        ? AppColors.darkTextSecondary
                        : AppColors.lightTextSecondary),
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// لافتة أوفلاين عائمة ومتحركة تشبه Dynamic Island
class _FloatingOfflineBanner extends StatelessWidget {
  const _FloatingOfflineBanner({
    required this.status,
    required this.onSyncTap,
  });

  final OfflineStatusState status;
  final VoidCallback onSyncTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isOffline = !status.isOnline;
    final fg = isOffline ? AppColors.warning : AppColors.primary;
    final bg = isDark
        ? const Color(0xFF141D33)
        : (isOffline ? const Color(0xFFFFFBEB) : const Color(0xFFEFF6FF));

    final msg = status.isSyncing
        ? 'جارٍ مزامنة البيانات التلقائية...'
        : (isOffline
            ? (status.pendingCount > 0
                ? 'وضع بدون إنترنت • ${status.pendingCount} عناصر بانتظار الرفع'
                : 'وضع بدون إنترنت • البيانات المحفوظة متاحة')
            : 'متصل • ${status.pendingCount} عناصر جاهزة للمزامنة');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: fg.withValues(alpha: 0.35),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            status.isSyncing
                ? Icons.sync_rounded
                : (isOffline ? Icons.wifi_off_rounded : Icons.cloud_done_rounded),
            color: fg,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              msg,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (status.isOnline && status.pendingCount > 0 && !status.isSyncing)
            GestureDetector(
              onTap: onSyncTap,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'مزامنة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
