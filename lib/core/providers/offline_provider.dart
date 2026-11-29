import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/offline_cache_service.dart';
import '../services/offline_sync_service.dart';

class OfflineStatusState {
  final bool isOnline;
  final bool isSyncing;
  final int pendingCount;
  final DateTime? lastSyncAt;
  final int lastSyncedBatchCount;

  const OfflineStatusState({
    this.isOnline = true,
    this.isSyncing = false,
    this.pendingCount = 0,
    this.lastSyncAt,
    this.lastSyncedBatchCount = 0,
  });

  OfflineStatusState copyWith({
    bool? isOnline,
    bool? isSyncing,
    int? pendingCount,
    DateTime? lastSyncAt,
    int? lastSyncedBatchCount,
  }) {
    return OfflineStatusState(
      isOnline: isOnline ?? this.isOnline,
      isSyncing: isSyncing ?? this.isSyncing,
      pendingCount: pendingCount ?? this.pendingCount,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
      lastSyncedBatchCount: lastSyncedBatchCount ?? this.lastSyncedBatchCount,
    );
  }
}

class OfflineStatusNotifier extends StateNotifier<OfflineStatusState> {
  OfflineStatusNotifier() : super(const OfflineStatusState()) {
    _init();
  }

  StreamSubscription<List<ConnectivityResult>>? _sub;
  void Function()? onDataSynced;

  Future<void> _init() async {
    await refreshStats();

    try {
      final results = await Connectivity().checkConnectivity();
      final online = _hasConnection(results);
      state = state.copyWith(isOnline: online);
      if (online && state.pendingCount > 0) {
        await syncNow();
      }

      _sub = Connectivity().onConnectivityChanged.listen((results) async {
        final nowOnline = _hasConnection(results);
        final wasOffline = !state.isOnline;
        state = state.copyWith(isOnline: nowOnline);

        if (nowOnline && (wasOffline || state.pendingCount > 0)) {
          await syncNow();
          onDataSynced?.call();
        }
      });
    } catch (_) {}
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<void> refreshStats() async {
    final q = await OfflineSyncService.instance.getQueue();
    final last = await OfflineCacheService.instance.getLastSyncAt();
    state = state.copyWith(
      pendingCount: q.length,
      lastSyncAt: last,
    );
  }

  void markOffline() {
    if (state.isOnline) {
      state = state.copyWith(isOnline: false);
    }
  }

  void markOnline() {
    if (!state.isOnline) {
      state = state.copyWith(isOnline: true);
    }
  }

  Future<SyncRunReport> syncNow() async {
    if (state.isSyncing) {
      return SyncRunReport(
        uploadedCount: 0,
        remainingCount: state.pendingCount,
      );
    }

    state = state.copyWith(isSyncing: true);
    final report = await OfflineSyncService.instance.syncPendingQueue();
    final last = await OfflineCacheService.instance.getLastSyncAt();

    state = state.copyWith(
      isSyncing: false,
      pendingCount: report.remainingCount,
      lastSyncAt: last ?? DateTime.now(),
      lastSyncedBatchCount: report.uploadedCount,
    );

    if (report.uploadedCount > 0) {
      onDataSynced?.call();
    }
    return report;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final offlineStatusProvider =
    StateNotifierProvider<OfflineStatusNotifier, OfflineStatusState>(
  (ref) => OfflineStatusNotifier(),
);
