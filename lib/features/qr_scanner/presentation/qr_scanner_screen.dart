import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/interactive_questions_sheet.dart';
import '../../student/domain/student_models.dart';
import '../../student/providers/student_providers.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    formats: const [BarcodeFormat.qrCode],
  );

  Position? _position;
  bool _gettingLocation = true;
  String? _locationError;
  bool _submitting = false;
  bool _flashOn = false;
  String? _lastScannedCode;
  QrScanResponse? _scanSuccess;

  @override
  void initState() {
    super.initState();
    _acquireGps();
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _acquireGps() async {
    setState(() {
      _gettingLocation = true;
      _locationError = null;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() {
          _gettingLocation = false;
          _locationError = 'خدمات الموقع (GPS) مغلقة. يرجى تفعيلها للتحضير.';
        });
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        setState(() {
          _gettingLocation = false;
          _locationError = 'تم رفض إذن الموقع الجغرافي. امنح الإذن من الإعدادات.';
        });
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      if (!mounted) return;
      setState(() {
        _position = pos;
        _gettingLocation = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _gettingLocation = false;
        _locationError = 'تعذر تحديد موقعك عبر GPS. حاول الاقتراب من نافذة القاعة.';
      });
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_submitting || _scanSuccess != null) return;
    final barcode = capture.barcodes.firstOrNull;
    final rawValue = barcode?.rawValue?.trim();
    if (rawValue == null || rawValue.isEmpty) return;

    if (_lastScannedCode == rawValue) return;
    _lastScannedCode = rawValue;

    if (_position == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('انتظر لحظة حتى يتم تثبيت موقعك الجغرافي (GPS)...'),
          backgroundColor: AppColors.warning,
        ),
      );
      _lastScannedCode = null;
      await _acquireGps();
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() => _submitting = true);

    try {
      final result = await ref.read(studentRepositoryProvider).scanQr(
            qrCodeValue: rawValue,
            latitude: _position!.latitude,
            longitude: _position!.longitude,
          );

      await _scannerController.stop();
      ref.invalidate(portalSummaryProvider);
      ref.invalidate(attendanceProvider);

      if (!mounted) return;

      await NotificationService.instance.showAlert(
        id: DateTime.now().millisecondsSinceEpoch % 100000,
        title: 'تم تسجيل حضورك بنجاح',
        body: '${result.courseName} — ${result.classroom}',
      );

      if (!mounted) return;
      setState(() {
        _submitting = false;
        _scanSuccess = result;
      });

      if (result.interactiveQuestions.isNotEmpty &&
          !result.hasAnsweredQuestions) {
        await showInteractiveQuestionsSheet(
          context: context,
          ref: ref,
          courseName: result.courseName,
          timetableId: result.timetableId,
          sessionId: result.sessionId,
          questions: result.interactiveQuestions,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) _lastScannedCode = null;
      });
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: AppColors.error),
              SizedBox(width: 8),
              Text('تعذر اعتماد التحضير'),
            ],
          ),
          content: Text(e.toString()),
          actions: [
            ElevatedButton(
              onPressed: () {
                _lastScannedCode = null;
                Navigator.pop(ctx);
              },
              child: const Text('إعادة المسح'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_scanSuccess != null) {
      final s = _scanSuccess!;
      return Scaffold(
        appBar: AppBar(title: const Text('تأكيد الحضور')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.verified_rounded,
                      color: AppColors.secondary, size: 64),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'تم توثيق حضورك!',
                textAlign: TextAlign.center,
                style: theme.textTheme.displaySmall,
              ),
              const SizedBox(height: 8),
              Text(
                s.message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 22),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _InfoRow('المقرر', s.courseName),
                      const Divider(),
                      _InfoRow('المحاضر', s.lecturerName),
                      const Divider(),
                      _InfoRow('القاعة', s.classroom),
                      if (s.distance != null) ...[
                        const Divider(),
                        _InfoRow('المسافة المقاسة', s.distance!),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('العودة للبوابة'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('مسح رمز الحضور QR'),
        actions: [
          IconButton(
            onPressed: () async {
              await _scannerController.toggleTorch();
              setState(() => _flashOn = !_flashOn);
            },
            icon: Icon(_flashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded),
          ),
          IconButton(
            onPressed: () => _scannerController.switchCamera(),
            icon: const Icon(Icons.cameraswitch_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _scannerController,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 245,
              height: 245,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _submitting ? AppColors.secondary : Colors.white,
                  width: 3,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 28,
            left: 18,
            right: 18,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white24),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_submitting)
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.2, color: Colors.white),
                        ),
                        SizedBox(width: 10),
                        Text('جارٍ التحقق من الرمز والموقع الجغرافي...',
                            style: TextStyle(color: Colors.white)),
                      ],
                    )
                  else if (_gettingLocation)
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: AppColors.primaryLight),
                        ),
                        SizedBox(width: 10),
                        Text('جارٍ تحديد موقعك عبر GPS...',
                            style: TextStyle(color: Colors.white70)),
                      ],
                    )
                  else if (_locationError != null)
                    Row(
                      children: [
                        const Icon(Icons.gps_off_rounded,
                            color: AppColors.error, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _locationError!,
                            style: const TextStyle(
                                color: Color(0xFFFCA5A5), fontSize: 12),
                          ),
                        ),
                        TextButton(
                          onPressed: _acquireGps,
                          child: const Text('تحديث'),
                        ),
                      ],
                    )
                  else
                    Row(
                      children: [
                        const Icon(Icons.gps_fixed_rounded,
                            color: AppColors.secondary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'الموقع محدد بدقة (${_position?.accuracy.round() ?? 0}م) — وجّه الكاميرا لرمز المحاضر',
                            style: const TextStyle(
                                color: Colors.white, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.titleMedium),
          ),
        ],
      ),
    );
  }
}
