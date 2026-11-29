import 'package:dio/dio.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/services/offline_cache_service.dart';
import '../../../core/services/offline_sync_service.dart';
import '../domain/student_models.dart';

class StudentRepository {
  final ApiClient _api = ApiClient.instance;
  final OfflineCacheService _cache = OfflineCacheService.instance;
  final OfflineSyncService _sync = OfflineSyncService.instance;

  Future<PortalSummaryData> getPortalSummary() async {
    try {
      final raw = await _api.get(ApiEndpoints.portalSummary);
      final map = Map<String, dynamic>.from(raw as Map);
      await _cache.saveJson('portal_summary', map);
      final summary = PortalSummaryData.fromJson(map);
      await NotificationService.instance
          .notifyIfNewAnnouncements(summary.rawAnnouncements);
      return summary;
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readMap('portal_summary');
        if (cached != null) return PortalSummaryData.fromJson(cached);
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getTimetable() async {
    try {
      final raw = await _api.get(ApiEndpoints.timetable);
      final map = Map<String, dynamic>.from(raw as Map);
      final list = (map['timetable'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      await _cache.saveJson('timetable', list);
      return list;
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readList('timetable');
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getAttendance() async {
    try {
      final raw = await _api.get(ApiEndpoints.attendance);
      final map = Map<String, dynamic>.from(raw as Map);
      await _cache.saveJson('attendance', map);
      return map;
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readMap('attendance');
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getGrades() async {
    try {
      final raw = await _api.get(ApiEndpoints.grades);
      final map = Map<String, dynamic>.from(raw as Map);
      final list = (map['grades'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      await _cache.saveJson('grades', list);
      return list;
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readList('grades');
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getAssignments() async {
    List<Map<String, dynamic>> list;
    try {
      final raw = await _api.get(ApiEndpoints.assignments);
      final map = Map<String, dynamic>.from(raw as Map);
      list = (map['assignments'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      await _cache.saveJson('assignments', list);
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readList('assignments');
        if (cached != null) {
          list = cached;
        } else {
          rethrow;
        }
      } else {
        rethrow;
      }
    }

    // دمج التكاليف المعلّقة في طابور الرفع بدون إنترنت كي يراها الطالب مباشرة
    final queue = await _sync.getQueue();
    final pendingAssignments =
        queue.where((t) => t.type == 'assignment_submit').toList();

    if (pendingAssignments.isNotEmpty) {
      list = list.map((item) {
        final match = pendingAssignments
            .where((t) =>
                (t.payload['assignment_id'] != null &&
                    t.payload['assignment_id'] == item['id']) ||
                (t.payload['submission_id'] != null &&
                    t.payload['submission_id'] == item['submission_id']))
            .firstOrNull;
        if (match == null) return item;
        final copy = Map<String, dynamic>.from(item);
        copy['has_submitted'] = true;
        copy['status'] = 'local_pending';
        copy['my_submission'] = {
          'submission_id': match.payload['submission_id'] ?? item['submission_id'],
          'submission_channel': 'online',
          'lecturer_id': match.payload['lecturer_id'],
          'lecturer_name': match.payload['lecturer_name'],
          'title': match.payload['title'],
          'notes': match.payload['notes'],
          'submitted_at': match.createdAt.substring(0, 16).replaceAll('T', ' '),
          'is_late': false,
          'grade_display': 'بانتظار الإنترنت للمزامنة ⏳',
        };
        return copy;
      }).toList();

      final freePending = pendingAssignments
          .where((t) =>
              t.payload['assignment_id'] == null &&
              t.payload['submission_id'] == null)
          .map((t) => <String, dynamic>{
                'id': null,
                'is_free_submission': true,
                'course_id': t.payload['course_id'],
                'course_name': t.payload['course_name'] ?? 'مقرر دراسي',
                'course_code': '',
                'lecturer_id': t.payload['lecturer_id'],
                'lecturer_name': t.payload['lecturer_name'] ?? 'أستاذ المقرر',
                'lecturers': const [],
                'part': 'تسليم مباشر',
                'assignment_type': 'direct',
                'title': t.payload['title'] ?? 'تكليف دراسي',
                'description':
                    t.payload['notes'] ?? 'تكليف محفوظ محلياً للمزامنة فور عودة الإنترنت',
                'week': null,
                'max_grade': 0,
                'submission_type': 'online',
                'is_mandatory': false,
                'due_date': null,
                'is_overdue': false,
                'has_submitted': true,
                'status': 'local_pending',
                'my_submission': {
                  'submission_channel': 'online',
                  'lecturer_id': t.payload['lecturer_id'],
                  'lecturer_name': t.payload['lecturer_name'],
                  'title': t.payload['title'],
                  'notes': t.payload['notes'],
                  'submitted_at':
                      t.createdAt.substring(0, 16).replaceAll('T', ' '),
                  'is_late': false,
                  'grade_display': 'بانتظار الإنترنت للمزامنة ⏳',
                },
              })
          .toList();

      if (freePending.isNotEmpty) {
        list = [...freePending, ...list];
      }
    }

    return list;
  }

  Future<String> submitAssignment({
    required int courseId,
    String? courseName,
    int? assignmentId,
    int? submissionId,
    int? lecturerId,
    String? lecturerName,
    required String title,
    String? notes,
    required String filePath,
  }) async {
    try {
      final formData = FormData.fromMap({
        'course_id': courseId,
        if (assignmentId != null) 'assignment_id': assignmentId,
        if (submissionId != null) 'submission_id': submissionId,
        if (lecturerId != null) 'lecturer_id': lecturerId,
        'title': title,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'file': await MultipartFile.fromFile(filePath),
      });

      final raw = await _api.post(
        ApiEndpoints.submitAssignment,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return (raw is Map ? raw['message']?.toString() : null) ??
          'تم تسليم التكليف بنجاح.';
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        await _sync.enqueueTask(
          type: 'assignment_submit',
          payload: {
            'course_id': courseId,
            if (courseName != null) 'course_name': courseName,
            if (assignmentId != null) 'assignment_id': assignmentId,
            if (submissionId != null) 'submission_id': submissionId,
            if (lecturerId != null) 'lecturer_id': lecturerId,
            if (lecturerName != null) 'lecturer_name': lecturerName,
            'title': title,
            if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
          },
          sourceFilePath: filePath,
        );
        return 'تم حفظ التكليف على جهازك (بدون إنترنت) وسيتم رفعه تلقائياً فور توفر الشبكة.';
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getExcuses() async {
    List<Map<String, dynamic>> list;
    try {
      final raw = await _api.get(ApiEndpoints.excuses);
      final map = Map<String, dynamic>.from(raw as Map);
      list = (map['excuses'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      await _cache.saveJson('excuses', list);
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readList('excuses');
        if (cached != null) {
          list = cached;
        } else {
          rethrow;
        }
      } else {
        rethrow;
      }
    }

    final queue = await _sync.getQueue();
    final pendingExcuses =
        queue.where((t) => t.type == 'excuse_submit').toList();

    if (pendingExcuses.isNotEmpty) {
      final localItems = pendingExcuses.map((t) => <String, dynamic>{
            'id': t.id,
            'course_id': t.payload['course_id'],
            'course_name': t.payload['course_name'] ?? 'عذر محفوظ محلياً',
            'lecturer_name':
                t.payload['lecturer_name'] ?? 'بانتظار الرفع التلقائي',
            'request_date': t.payload['request_date'] ?? '',
            'reason': t.payload['reason'] ?? '',
            'response_status': 0,
            'status_text': 'بانتظار الإنترنت للمزامنة ⏳',
          });
      list = [...localItems, ...list];
    }

    return list;
  }

  Future<String> submitExcuse({
    required int courseId,
    String? courseName,
    int? lecturerId,
    String? lecturerName,
    required String requestDate,
    required String reason,
    String? filePath,
  }) async {
    try {
      final formData = FormData.fromMap({
        'course_id': courseId,
        if (lecturerId != null) 'lecturer_id': lecturerId,
        'request_date': requestDate,
        'reason': reason,
        if (filePath != null && filePath.isNotEmpty)
          'file': await MultipartFile.fromFile(filePath),
      });

      final raw = await _api.post(
        ApiEndpoints.excuses,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return (raw is Map ? raw['message']?.toString() : null) ??
          'تم إرسال العذر بنجاح.';
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        await _sync.enqueueTask(
          type: 'excuse_submit',
          payload: {
            'course_id': courseId,
            if (courseName != null) 'course_name': courseName,
            if (lecturerId != null) 'lecturer_id': lecturerId,
            if (lecturerName != null) 'lecturer_name': lecturerName,
            'request_date': requestDate,
            'reason': reason,
          },
          sourceFilePath: filePath,
        );
        return 'تم حفظ العذر على جهازك (بدون إنترنت) وسيتم إرساله تلقائياً عند توفر الاتصال.';
      }
      rethrow;
    }
  }

  Future<List<AnnouncementItem>> getAnnouncements() async {
    try {
      final raw = await _api.get(ApiEndpoints.announcements);
      final map = Map<String, dynamic>.from(raw as Map);
      final list = (map['announcements'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      await _cache.saveJson('announcements', list);
      await NotificationService.instance.notifyIfNewAnnouncements(list);
      return list.map(AnnouncementItem.fromJson).toList();
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readList('announcements');
        if (cached != null) {
          return cached.map(AnnouncementItem.fromJson).toList();
        }
      }
      rethrow;
    }
  }

  Future<void> markAnnouncementRead({
    int? notificationId,
    bool markAll = false,
  }) async {
    final payload = {
      if (notificationId != null) 'notification_id': notificationId,
      if (markAll) 'mark_all': true,
    };
    try {
      await _api.post(ApiEndpoints.markAnnouncementRead, data: payload);
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        await _sync.enqueueTask(type: 'mark_read', payload: payload);
      } else {
        rethrow;
      }
    }
  }

  Future<Map<String, dynamic>> getStudyPlan() async {
    try {
      final raw = await _api.get(ApiEndpoints.studyPlan);
      final map = Map<String, dynamic>.from(raw as Map);
      await _cache.saveJson('study_plan', map);
      return map;
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readMap('study_plan');
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getUnderstandingAnalytics() async {
    try {
      final raw = await _api.get(ApiEndpoints.understandingAnalytics);
      final map = Map<String, dynamic>.from(raw as Map);
      await _cache.saveJson('understanding', map);
      return map;
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readMap('understanding');
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<QrScanResponse> scanQr({
    required String qrCodeValue,
    required double latitude,
    required double longitude,
  }) async {
    final raw = await _api.post(
      ApiEndpoints.scanQr,
      data: {
        'qr_code_value': qrCodeValue.trim(),
        'latitude': latitude,
        'longitude': longitude,
      },
    );
    return QrScanResponse.fromJson(Map<String, dynamic>.from(raw as Map));
  }

  Future<String> submitLectureAnswers({
    required int timetableId,
    int? sessionId,
    required Map<int, String> answers,
  }) async {
    final payload = {
      'timetable_id': timetableId,
      if (sessionId != null) 'session_id': sessionId,
      'answers': answers.entries
          .map((e) => {'question_id': e.key, 'answer_value': e.value})
          .toList(),
    };

    try {
      final raw = await _api.post(ApiEndpoints.submitLectureAnswers, data: payload);
      return (raw is Map ? raw['message']?.toString() : null) ??
          'تم توثيق إجاباتك بنجاح!';
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        await _sync.enqueueTask(type: 'lecture_answers', payload: payload);
        return 'تم حفظ إجاباتك محلياً وسيتم إرسالها فور توفر الإنترنت.';
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getQaPending() async {
    try {
      final raw = await _api.get(ApiEndpoints.qaPending);
      final list = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : const <Map<String, dynamic>>[];
      await _cache.saveJson('qa_pending', list);
      return list;
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readList('qa_pending');
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getQaForm(int campaignId) async {
    try {
      final raw = await _api.get(ApiEndpoints.qaForm(campaignId));
      final map = Map<String, dynamic>.from(raw as Map);
      await _cache.saveJson('qa_form_$campaignId', map);
      return map;
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        final cached = await _cache.readMap('qa_form_$campaignId');
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<String> submitQaEvaluation({
    required int campaignId,
    required int courseId,
    required int lecturerId,
    required Map<int, int> answers,
  }) async {
    final payload = {
      'campaign_id': campaignId,
      'course_id': courseId,
      'lecturer_id': lecturerId,
      'answers': answers.entries
          .map((e) => {'question_id': e.key, 'value': e.value})
          .toList(),
    };
    try {
      final raw = await _api.post(ApiEndpoints.qaSubmit, data: payload);
      return (raw is Map ? raw['message']?.toString() : null) ??
          'تم حفظ التقييم بنجاح!';
    } on ApiException catch (e) {
      if (e.isNetworkUnreachable) {
        await _sync.enqueueTask(type: 'qa_submit', payload: payload);
        return 'تم حفظ التقييم محلياً وسيتم رفعه تلقائياً عند توفر الإنترنت.';
      }
      rethrow;
    }
  }
}
