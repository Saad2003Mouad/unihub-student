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

class _QrScannerScreenState extends ConsumerState<QrScannerScreen>
    with SingleTickerProviderStateMixin {
  final MobileScannerController _scannerController = MobileScannerController(
    detectionSpeed: DetectionSpeed.normal,
    formats: const [BarcodeFormat.qrCode],
  );

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnim;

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
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _acquireGps();
  }

  @override
  void dispose() {
    _scannerController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _acquireGps() async {
    setState(() { _gettingLocation = true; _locationError = null; });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() { _gettingLocation = false; _locationError = 'خدمات GPS مغلقة. يرجى تفعيلها.'; });
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        setState(() { _gettingLocation = false; _locationError = 'تم رفض إذن الموقع. امنح الإذن من الإعدادات.'; });
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );
      if (!mounted) return;
      setState(() { _position = pos; _gettingLocation = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _gettingLocation = false; _locationError = 'تعذر تحديد موقعك. اقترب من نافذة القاعة.'; });
    }
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_submitting || _scanSuccess != null) return;
    final rawValue = capture.barcodes.firstOrNull?.rawValue?.trim();
    if (rawValue == null || rawValue.isEmpty) return;
    if (_lastScannedCode == rawValue) return;
    _lastScannedCode = rawValue;

    if (_position == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('انتظر حتى يتم تثبيت موقعك (GPS)...'),
        backgroundColor: AppColors.warning,
      ));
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
      setState(() { _submitting = false; _scanSuccess = result; });

      if (result.interactiveQuestions.isNotEmpty && !result.hasAnsweredQuestions) {
        await showInteractiveQuestionsSheet(
          context: context, ref: ref,
          courseName: result.courseName, timetableId: result.timetableId,
          sessionId: result.sessionId, questions: result.interactiveQuestions,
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.error),
            SizedBox(width: 8),
            Text('تعذر اعتماد التحضير'),
          ]),
          content: Text(e.toString()),
          actions: [
            ElevatedButton(
              onPressed: () { _lastScannedCode = null; Navigator.pop(ctx); },
              child: const Text('إعادة المسح'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_scanSuccess != null) {
      return _buildSuccessPage(_scanSuccess!);
    }
    return _buildScannerPage();
  }

  Widget _buildSuccessPage(QrScanResponse s) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF0A1628), Color(0xFF0D2137)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Success icon
                Center(
                  child: Container(
                    width: 100, height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [AppColors.secondary, Color(0xFF10B981)],
                      ),
                      boxShadow: [
                        BoxShadow(color: AppColors.secondary.withValues(alpha: 0.4), blurRadius: 30, spreadRadius: 4),
                      ],
                    ),
                    child: const Icon(Icons.verified_rounded, color: Colors.white, size: 54),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'تم توثيق حضورك!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  s.message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 14),
                ),
                const SizedBox(height: 28),
                // Info card
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: Colors.white.withValues(alpha: 0.08),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
                  ),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      _SuccessRow(Icons.menu_book_rounded, 'المقرر', s.courseName),
                      const Divider(color: Colors.white12, height: 20),
                      _SuccessRow(Icons.person_rounded, 'المحاضر', s.lecturerName),
                      const Divider(color: Colors.white12, height: 20),
                      _SuccessRow(Icons.location_on_rounded, 'القاعة', s.classroom),
                      if (s.distance != null) ...[
                        const Divider(color: Colors.white12, height: 20),
                        _SuccessRow(Icons.radar_rounded, 'المسافة المقاسة', s.distance!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: () => context.pop(),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text('العودة للبوابة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScannerPage() {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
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
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Camera
          MobileScanner(controller: _scannerController, onDetect: _onDetect),

          // Dark overlay vignette
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center, radius: 0.7,
                colors: [Colors.transparent, Colors.black.withValues(alpha: 0.6)],
              ),
            ),
          ),

          // Scan frame
          Center(
            child: ScaleTransition(
              scale: _pulseAnim,
              child: Container(
                width: 240, height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _submitting ? AppColors.secondary : Colors.white,
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (_submitting ? AppColors.secondary : AppColors.primary)
                          .withValues(alpha: 0.4),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: _submitting
                    ? const Center(child: CircularProgressIndicator(color: AppColors.secondary, strokeWidth: 3))
                    : null,
              ),
            ),
          ),

          // Corner decorators
          Center(child: _CornerDecorators(submitting: _submitting)),

          // Status bar at bottom
          Positioned(
            bottom: 28, left: 18, right: 18,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_submitting)
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(width: 18, height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.secondary)),
                          SizedBox(width: 10),
                          Text('جارٍ التحقق من الرمز والموقع...', style: TextStyle(color: Colors.white)),
                        ],
                      )
                    else if (_gettingLocation)
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryLight)),
                          SizedBox(width: 10),
                          Text('جارٍ تحديد موقعك (GPS)...', style: TextStyle(color: Colors.white70)),
                        ],
                      )
                    else if (_locationError != null)
                      Row(
                        children: [
                          const Icon(Icons.gps_off_rounded, color: AppColors.error, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_locationError!,
                              style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 12))),
                          TextButton(
                            onPressed: _acquireGps,
                            child: const Text('تحديث', style: TextStyle(color: AppColors.primaryLight)),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          const Icon(Icons.gps_fixed_rounded, color: AppColors.secondary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: Text(
                            'الموقع محدد (${_position?.accuracy.round() ?? 0}م) — وجّه الكاميرا للرمز',
                            style: const TextStyle(color: Colors.white, fontSize: 12.5),
                          )),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerDecorators extends StatelessWidget {
  const _CornerDecorators({required this.submitting});
  final bool submitting;

  @override
  Widget build(BuildContext context) {
    final color = submitting ? AppColors.secondary : Colors.white;
    const size = 240.0;
    const corner = 24.0;
    const thickness = 4.0;
    const len = 28.0;

    return SizedBox(
      width: size, height: size,
      child: Stack(
        children: [
          // Top-right
          Positioned(top: 0, right: 0, child: _Corner(color: color, corner: corner, t: thickness, len: len, top: true, right: true)),
          // Top-left
          Positioned(top: 0, left: 0, child: _Corner(color: color, corner: corner, t: thickness, len: len, top: true, right: false)),
          // Bottom-right
          Positioned(bottom: 0, right: 0, child: _Corner(color: color, corner: corner, t: thickness, len: len, top: false, right: true)),
          // Bottom-left
          Positioned(bottom: 0, left: 0, child: _Corner(color: color, corner: corner, t: thickness, len: len, top: false, right: false)),
        ],
      ),
    );
  }
}

class _Corner extends StatelessWidget {
  const _Corner({
    required this.color, required this.corner, required this.t,
    required this.len, required this.top, required this.right,
  });
  final Color color;
  final double corner, t, len;
  final bool top, right;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(len + corner, len + corner),
      painter: _CornerPainter(color: color, corner: corner, t: t, len: len, top: top, right: right),
    );
  }
}

class _CornerPainter extends CustomPainter {
  _CornerPainter({required this.color, required this.corner, required this.t, required this.len, required this.top, required this.right});
  final Color color;
  final double corner, t, len;
  final bool top, right;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = t
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    // Draw two lines from the corner
    final cx = right ? 0.0 : size.width;
    final cy = top ? 0.0 : size.height;

    // Horizontal line
    final hx2 = right ? len : size.width - len;
    canvas.drawLine(Offset(cx, cy), Offset(hx2, cy), paint);

    // Vertical line
    final vy2 = top ? len : size.height - len;
    canvas.drawLine(Offset(cx, cy), Offset(cx, vy2), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SuccessRow extends StatelessWidget {
  const _SuccessRow(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.white54),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        const Spacer(),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.end,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      ],
    );
  }
}
