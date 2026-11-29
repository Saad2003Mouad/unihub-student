/// ثوابت التطبيق ونقاط النهاية الرسمية لنظام UniHub API.
class AppConstants {
  AppConstants._();

  static const String defaultBaseUrl = 'https://test-uni-hub-api.vercel.app/api/v1';
  static const String appName = 'UniHub Student';
  static const String appNameAr = 'UniHub Student';
  static const String appVersion = '1.0.0';

  // Storage keys
  static const String keyAuthToken = 'auth_token';
  static const String keyUserJson = 'user_json';
  static const String keyOfflineBackupUser = 'offline_backup_user_json';
  static const String keyOfflineBackupIdentifier = 'offline_backup_identifier';
  static const String keyOfflineSyncQueue = 'offline_sync_queue';
  static const String keyLastSyncAt = 'offline_last_sync_at';
  static const String keyDeviceMac = 'device_mac_id';
  static const String keyFcmToken = 'fcm_token';
  static const String keyRequirePasswordChange = 'require_password_change';
  static const String keySavedIdentifier = 'saved_identifier';
  static const String keySavedPasswordForBio = 'saved_password_bio';
  static const String keyBiometricEnabled = 'biometric_enabled';
  static const String keyThemeMode = 'theme_mode';
  static const String keySoundEnabled = 'notification_sound_enabled';
  static const String keyVibrationEnabled = 'notification_vibration_enabled';
  static const String keySeenAnnouncementIds = 'seen_announcement_ids';
  static const String keyServerUrl = 'custom_server_url';

  // Timeouts (ms)
  static const int connectTimeoutMs = 15000;
  static const int receiveTimeoutMs = 25000;
  static const int sendTimeoutMs = 25000;

  // Android Notification Channel
  static const String alertChannelId = 'unihub_alerts';
  static const String alertChannelName = 'تنبيهات وإشعارات UniHub Student';
  static const String alertChannelDesc =
      'إشعارات المحاضرات، التكاليف، الأعذار، وتنبيهات الدكاترة المباشرة مع الصوت';
}

class ApiEndpoints {
  ApiEndpoints._();

  // Auth
  static const String login = '/auth/login';
  static const String me = '/auth/me';
  static const String logout = '/auth/logout';
  static const String changePassword = '/auth/change-password';
  static const String fcmToken = '/auth/fcm-token';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  // Student Portal
  static const String portalSummary = '/student/portal-summary';
  static const String timetable = '/student/timetable';
  static const String attendance = '/student/attendance';
  static const String grades = '/student/grades';
  static const String assignments = '/student/assignments';
  static const String submitAssignment = '/student/assignments/submit';
  static const String excuses = '/student/excuses';
  static const String announcements = '/student/announcements';
  static const String markAnnouncementRead = '/student/announcements/mark-read';
  static const String studyPlan = '/student/study-plan';
  static const String understandingAnalytics = '/student/understanding-analytics';
  static const String scanQr = '/student/scan-qr';
  static const String submitLectureAnswers = '/student/submit-lecture-answers';

  // QA Student Evaluation
  static const String qaPending = '/qa/student/pending';
  static String qaForm(int campaignId) => '/qa/student/form/$campaignId';
  static const String qaSubmit = '/qa/student/submit';
}
