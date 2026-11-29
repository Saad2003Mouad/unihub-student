import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../network/api_client.dart';
import '../network/api_exception.dart';
import 'notification_service.dart';

class OfflineSyncTask {
  final String id;
  final String type; // assignment_submit, excuse_submit, mark_read, lecture_answers, qa_submit
  final Map<String, dynamic> payload;
  final String? localFilePath;
  final String createdAt;

  const OfflineSyncTask({
    required this.id,
    required this.type,
    required this.payload,
    this.localFilePath,
    required this.createdAt,
  });

  factory OfflineSyncTask.fromJson(Map<String, dynamic> j) => OfflineSyncTask(
        id: j['id']?.toString() ?? '',
        type: j['type']?.toString() ?? '',
        payload: Map<String, dynamic>.from(j['payload'] as Map? ?? {}),
        localFilePath: j['local_file_path']?.toString(),
        createdAt: j['created_at']?.toString() ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'payload': payload,
        'local_file_path': localFilePath,
        'created_at': createdAt,
      };
}

class SyncRunReport {
  final int uploadedCount;
  final int remainingCount;
  const SyncRunReport({
    required this.uploadedCount,
    required this.remainingCount,
  });
}

/// طابور المزامنة الذكي بدون إنترنت:
/// يحفظ الملفات والعمليات محلياً بشكل دائم ويرفعها تلقائياً عند توفر الاتصال.
class OfflineSyncService {
  OfflineSyncService._();
  static final OfflineSyncService instance = OfflineSyncService._();

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  Future<List<OfflineSyncTask>> getQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.keyOfflineSyncQueue);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => OfflineSyncTask.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveQueue(List<OfflineSyncTask> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.keyOfflineSyncQueue,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  /// نسخ الملف المختار لمجلد التطبيق الدائم كي لا يحذفه النظام قبل توفر الإنترنت.
  Future<String?> _persistFileCopy(String? originalPath) async {
    if (originalPath == null || originalPath.isEmpty) return null;
    final src = File(originalPath);
    if (!src.existsSync()) return null;

    final docs = await getApplicationDocumentsDirectory();
    final folder = Directory(p.join(docs.path, 'offline_uploads'));
    if (!folder.existsSync()) {
      folder.createSync(recursive: true);
    }

    final ext = p.extension(originalPath);
    final destPath = p.join(
      folder.path,
      'q_${DateTime.now().millisecondsSinceEpoch}$ext',
    );
    await src.copy(destPath);
    return destPath;
  }

  Future<void> enqueueTask({
    required String type,
    required Map<String, dynamic> payload,
    String? sourceFilePath,
  }) async {
    final persistedFile = await _persistFileCopy(sourceFilePath);
    final queue = await getQueue();

    final id = '${type}_${DateTime.now().microsecondsSinceEpoch}';

    // إذا كان تسليم تكليف لنفس assignment_id موجوداً مسبقاً، نستبدله بالأحدث
    if (type == 'assignment_submit' && payload['assignment_id'] != null) {
      queue.removeWhere(
        (t) =>
            t.type == 'assignment_submit' &&
            t.payload['assignment_id'] == payload['assignment_id'],
      );
    }

    queue.add(
      OfflineSyncTask(
        id: id,
        type: type,
        payload: payload,
        localFilePath: persistedFile,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );

    await _saveQueue(queue);
  }

  Future<SyncRunReport> syncPendingQueue() async {
    if (_isSyncing) {
      final q = await getQueue();
      return SyncRunReport(uploadedCount: 0, remainingCount: q.length);
    }

    final queue = await getQueue();
    if (queue.isEmpty) {
      return const SyncRunReport(uploadedCount: 0, remainingCount: 0);
    }

    _isSyncing = true;
    var uploaded = 0;
    final remaining = <OfflineSyncTask>[];
    var networkDropped = false;

    try {
      for (final task in queue) {
        if (networkDropped) {
          remaining.add(task);
          continue;
        }

        try {
          await _executeTask(task);
          uploaded++;
          if (task.localFilePath != null) {
            final f = File(task.localFilePath!);
            if (f.existsSync()) {
              try {
                await f.delete();
              } catch (_) {}
            }
          }
        } on ApiException catch (e) {
          if (e.isNetworkUnreachable) {
            networkDropped = true;
            remaining.add(task);
          } else {
            // خطأ منطقي من الخادم (مثلاً موعد انتهى كلياً أو تم التسليم مسبقاً) — لا نعلّقه للأبد
          }
        } catch (_) {
          networkDropped = true;
          remaining.add(task);
        }
      }

      await _saveQueue(remaining);

      if (uploaded > 0) {
        await NotificationService.instance.showAlert(
          id: 88800 + uploaded,
          title: 'اكتملت المزامنة التلقائية ✅',
          body: 'تم رفع $uploaded مهام/تكاليف بنجاح فور توفر الإنترنت.',
          payload: 'assignments',
        );
      }

      return SyncRunReport(
        uploadedCount: uploaded,
        remainingCount: remaining.length,
      );
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> _executeTask(OfflineSyncTask task) async {
    final api = ApiClient.instance;

    switch (task.type) {
      case 'assignment_submit':
        final filePath = task.localFilePath;
        final map = Map<String, dynamic>.from(task.payload);
        if (filePath != null && File(filePath).existsSync()) {
          map['file'] = await MultipartFile.fromFile(filePath);
        }
        await api.post(
          ApiEndpoints.submitAssignment,
          data: FormData.fromMap(map),
          options: Options(contentType: 'multipart/form-data'),
        );
        break;

      case 'excuse_submit':
        final filePath = task.localFilePath;
        final map = Map<String, dynamic>.from(task.payload);
        if (filePath != null && File(filePath).existsSync()) {
          map['file'] = await MultipartFile.fromFile(filePath);
        }
        await api.post(
          ApiEndpoints.excuses,
          data: FormData.fromMap(map),
          options: Options(contentType: 'multipart/form-data'),
        );
        break;

      case 'mark_read':
        await api.post(ApiEndpoints.markAnnouncementRead, data: task.payload);
        break;

      case 'lecture_answers':
        await api.post(ApiEndpoints.submitLectureAnswers, data: task.payload);
        break;

      case 'qa_submit':
        await api.post(ApiEndpoints.qaSubmit, data: task.payload);
        break;
    }
  }
}
