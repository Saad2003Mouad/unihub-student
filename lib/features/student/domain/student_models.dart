// نماذج بيانات بوابة الطالب المطابقة لـ StudentPortalController و QaEvaluationController.

class StudentProfile {
  final int id;
  final int userId;
  final String fullName;
  final String academicNumber;
  final String email;
  final String phone;
  final String collegeName;
  final String departmentName;
  final String programName;
  final String levelName;
  final String semesterName;
  final String? blockName;
  final String groupName;

  const StudentProfile({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.academicNumber,
    required this.email,
    required this.phone,
    required this.collegeName,
    required this.departmentName,
    required this.programName,
    required this.levelName,
    required this.semesterName,
    this.blockName,
    required this.groupName,
  });

  factory StudentProfile.fromJson(Map<String, dynamic> j) => StudentProfile(
        id: (j['id'] as num?)?.toInt() ?? 0,
        userId: (j['user_id'] as num?)?.toInt() ?? 0,
        fullName: j['full_name']?.toString() ?? '',
        academicNumber: j['academic_number']?.toString() ?? '',
        email: j['email']?.toString() ?? '',
        phone: j['phone']?.toString() ?? '',
        collegeName: j['college_name']?.toString() ?? '',
        departmentName: j['department_name']?.toString() ?? '',
        programName: j['program_name']?.toString() ?? '',
        levelName: j['level_name']?.toString() ?? '',
        semesterName: j['semester_name']?.toString() ?? '',
        blockName: j['block_name']?.toString(),
        groupName: j['group_name']?.toString() ?? '',
      );
}

class AttendanceStats {
  final double rate;
  final int totalSessions;
  final int attended;
  final int excused;
  final int absent;
  final double safeThreshold;

  const AttendanceStats({
    this.rate = 0,
    this.totalSessions = 0,
    this.attended = 0,
    this.excused = 0,
    this.absent = 0,
    this.safeThreshold = 75,
  });

  factory AttendanceStats.fromJson(Map<String, dynamic> j) => AttendanceStats(
        rate: (j['rate'] as num?)?.toDouble() ?? 0,
        totalSessions: (j['total_sessions'] as num?)?.toInt() ?? 0,
        attended: (j['attended'] as num?)?.toInt() ?? 0,
        excused: (j['excused'] as num?)?.toInt() ?? 0,
        absent: (j['absent'] as num?)?.toInt() ?? 0,
        safeThreshold: (j['safe_threshold'] as num?)?.toDouble() ?? 75,
      );
}

class LectureAttachment {
  final int id;
  final String title;
  final String type;
  final String url;

  const LectureAttachment({
    required this.id,
    required this.title,
    required this.type,
    required this.url,
  });

  factory LectureAttachment.fromJson(Map<String, dynamic> j) => LectureAttachment(
        id: (j['id'] as num?)?.toInt() ?? 0,
        title: j['title']?.toString() ?? 'مرفق',
        type: j['type']?.toString() ?? 'link',
        url: j['url']?.toString() ?? '',
      );
}

class InteractiveQuestion {
  final int id;
  final String question;
  final String type;
  final List<String> options;

  const InteractiveQuestion({
    required this.id,
    required this.question,
    required this.type,
    required this.options,
  });

  factory InteractiveQuestion.fromJson(Map<String, dynamic> j) => InteractiveQuestion(
        id: (j['id'] as num?)?.toInt() ?? 0,
        question: j['question']?.toString() ?? '',
        type: j['type']?.toString() ?? 'MCQ',
        options: (j['options'] as List?)?.map((e) => e.toString()).toList() ?? const [],
      );
}

class TodayLecture {
  final int timetableId;
  final int? sessionId;
  final int courseId;
  final String courseName;
  final String courseCode;
  final String lecturerName;
  final String classroom;
  final String startTime;
  final String endTime;
  final String lectureType;
  final int statusCode; // 0: scheduled, 1: live, 2: finished
  final String statusText;
  final bool isAttended;
  final bool hasAnsweredQuestions;
  final List<LectureAttachment> attachments;
  final List<InteractiveQuestion> interactiveQuestions;

  const TodayLecture({
    required this.timetableId,
    this.sessionId,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.lecturerName,
    required this.classroom,
    required this.startTime,
    required this.endTime,
    required this.lectureType,
    required this.statusCode,
    required this.statusText,
    required this.isAttended,
    required this.hasAnsweredQuestions,
    this.attachments = const [],
    this.interactiveQuestions = const [],
  });

  factory TodayLecture.fromJson(Map<String, dynamic> j) => TodayLecture(
        timetableId: (j['timetable_id'] as num?)?.toInt() ?? 0,
        sessionId: (j['session_id'] as num?)?.toInt(),
        courseId: (j['course_id'] as num?)?.toInt() ?? 0,
        courseName: j['course_name']?.toString() ?? '',
        courseCode: j['course_code']?.toString() ?? '',
        lecturerName: j['lecturer_name']?.toString() ?? '',
        classroom: j['classroom']?.toString() ?? '',
        startTime: j['start_time']?.toString() ?? '',
        endTime: j['end_time']?.toString() ?? '',
        lectureType: j['lecture_type']?.toString() ?? 'نظري',
        statusCode: (j['status_code'] as num?)?.toInt() ?? 0,
        statusText: j['status_text']?.toString() ?? '',
        isAttended: j['is_attended'] == true,
        hasAnsweredQuestions: j['has_answered_questions'] == true,
        attachments: (j['attachments'] as List?)
                ?.map((e) => LectureAttachment.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
        interactiveQuestions: (j['interactive_questions'] as List?)
                ?.map((e) => InteractiveQuestion.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList() ??
            const [],
      );
}

class RegisteredCourse {
  final int courseId;
  final String courseName;
  final String courseCode;
  final int creditHours;
  final String lecturerName;
  final List<Map<String, dynamic>> lecturers;

  const RegisteredCourse({
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.creditHours,
    required this.lecturerName,
    this.lecturers = const [],
  });

  factory RegisteredCourse.fromJson(Map<String, dynamic> j) => RegisteredCourse(
        courseId: (j['course_id'] as num?)?.toInt() ?? 0,
        courseName: j['course_name']?.toString() ?? '',
        courseCode: j['course_code']?.toString() ?? '',
        creditHours: (j['credit_hours'] as num?)?.toInt() ?? 0,
        lecturerName: j['lecturer_name']?.toString() ?? '',
        lecturers: (j['lecturers'] as List?)
                ?.map((e) => Map<String, dynamic>.from(e as Map))
                .toList() ??
            const [],
      );
}

class AnnouncementItem {
  final int id;
  final String subject;
  final String message;
  final String sender;
  final String date;
  final bool isPersonal;
  final String notificationType;
  final bool isRead;

  const AnnouncementItem({
    required this.id,
    required this.subject,
    required this.message,
    required this.sender,
    required this.date,
    this.isPersonal = false,
    this.notificationType = 'general',
    this.isRead = false,
  });

  factory AnnouncementItem.fromJson(Map<String, dynamic> j) => AnnouncementItem(
        id: (j['id'] as num?)?.toInt() ?? 0,
        subject: j['subject']?.toString() ?? '',
        message: j['message']?.toString() ?? '',
        sender: j['sender']?.toString() ?? 'أستاذ المقرر',
        date: j['date']?.toString() ?? '',
        isPersonal: j['is_personal'] == true,
        notificationType: j['notification_type']?.toString() ?? 'general',
        isRead: j['is_read'] == true,
      );

  AnnouncementItem copyWith({bool? isRead}) => AnnouncementItem(
        id: id,
        subject: subject,
        message: message,
        sender: sender,
        date: date,
        isPersonal: isPersonal,
        notificationType: notificationType,
        isRead: isRead ?? this.isRead,
      );
}

class PortalSummaryData {
  final StudentProfile student;
  final AttendanceStats stats;
  final List<TodayLecture> todayLectures;
  final List<RegisteredCourse> registeredCourses;
  final List<AnnouncementItem> announcements;
  final List<Map<String, dynamic>> rawAnnouncements;

  const PortalSummaryData({
    required this.student,
    required this.stats,
    required this.todayLectures,
    required this.registeredCourses,
    required this.announcements,
    required this.rawAnnouncements,
  });

  factory PortalSummaryData.fromJson(Map<String, dynamic> j) {
    final annsRaw = (j['announcements'] as List?)
            ?.map((e) => Map<String, dynamic>.from(e as Map))
            .toList() ??
        const <Map<String, dynamic>>[];

    return PortalSummaryData(
      student: StudentProfile.fromJson(
        Map<String, dynamic>.from(j['student'] as Map? ?? {}),
      ),
      stats: AttendanceStats.fromJson(
        Map<String, dynamic>.from(j['attendance_stats'] as Map? ?? {}),
      ),
      todayLectures: (j['today_lectures'] as List?)
              ?.map((e) => TodayLecture.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      registeredCourses: (j['registered_courses'] as List?)
              ?.map((e) => RegisteredCourse.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
      announcements: annsRaw.map(AnnouncementItem.fromJson).toList(),
      rawAnnouncements: annsRaw,
    );
  }
}

class QrScanResponse {
  final bool status;
  final bool alreadyRecorded;
  final String message;
  final int timetableId;
  final int? sessionId;
  final String courseName;
  final String lecturerName;
  final String classroom;
  final String? distance;
  final bool hasAnsweredQuestions;
  final List<InteractiveQuestion> interactiveQuestions;

  const QrScanResponse({
    required this.status,
    required this.alreadyRecorded,
    required this.message,
    required this.timetableId,
    this.sessionId,
    required this.courseName,
    required this.lecturerName,
    required this.classroom,
    this.distance,
    required this.hasAnsweredQuestions,
    required this.interactiveQuestions,
  });

  factory QrScanResponse.fromJson(Map<String, dynamic> j) {
    final data = Map<String, dynamic>.from(j['data'] as Map? ?? {});
    return QrScanResponse(
      status: j['status'] == true,
      alreadyRecorded: j['already_recorded'] == true,
      message: j['message']?.toString() ?? 'تم تسجيل الحضور بنجاح.',
      timetableId: (data['timetable_id'] as num?)?.toInt() ?? 0,
      sessionId: (data['session_id'] as num?)?.toInt(),
      courseName: data['course_name']?.toString() ?? j['course_name']?.toString() ?? 'المقرر',
      lecturerName: data['lecturer_name']?.toString() ?? 'المحاضر',
      classroom: data['classroom']?.toString() ?? 'القاعة',
      distance: data['distance']?.toString(),
      hasAnsweredQuestions: data['has_answered_questions'] == true,
      interactiveQuestions: (data['interactive_questions'] as List?)
              ?.map((e) => InteractiveQuestion.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          const [],
    );
  }
}
