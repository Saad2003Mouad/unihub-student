import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/student_repository.dart';
import '../domain/student_models.dart';

final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => StudentRepository(),
);

final portalSummaryProvider = FutureProvider.autoDispose<PortalSummaryData>(
  (ref) => ref.watch(studentRepositoryProvider).getPortalSummary(),
);

final timetableProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(studentRepositoryProvider).getTimetable(),
);

final attendanceProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.watch(studentRepositoryProvider).getAttendance(),
);

final gradesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(studentRepositoryProvider).getGrades(),
);

final assignmentsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(studentRepositoryProvider).getAssignments(),
);

final excusesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(studentRepositoryProvider).getExcuses(),
);

final announcementsProvider = FutureProvider.autoDispose<List<AnnouncementItem>>(
  (ref) => ref.watch(studentRepositoryProvider).getAnnouncements(),
);

final studyPlanProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.watch(studentRepositoryProvider).getStudyPlan(),
);

final understandingProvider = FutureProvider.autoDispose<Map<String, dynamic>>(
  (ref) => ref.watch(studentRepositoryProvider).getUnderstandingAnalytics(),
);

final qaPendingProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>(
  (ref) => ref.watch(studentRepositoryProvider).getQaPending(),
);
