import 'dart:io';
import 'dart:math';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

class DeviceDetails {
  final String macAddress;
  final String deviceName;
  final String osType;

  const DeviceDetails({
    required this.macAddress,
    required this.deviceName,
    required this.osType,
  });

  Map<String, dynamic> toJson() => {
        'mac_address': macAddress,
        'device_name': deviceName,
        'os_type': osType,
      };
}

/// خدمة التعرف على الجهاز لتقييد جهاز الطالب بشكل ثابت وآمن.
class DeviceService {
  DeviceService._();
  static final DeviceService instance = DeviceService._();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();

  Future<DeviceDetails> getDeviceDetails() async {
    var deviceId = await _storage.read(key: AppConstants.keyDeviceMac);
    final prefs = await SharedPreferences.getInstance();
    deviceId ??= prefs.getString(AppConstants.keyDeviceMac);

    String modelName = 'Android Phone';
    String osVersion = 'Android';

    try {
      if (Platform.isAndroid) {
        final info = await _deviceInfo.androidInfo;
        final brand = info.brand.trim();
        final model = info.model.trim();
        modelName = brand.isNotEmpty
            ? '${brand[0].toUpperCase()}${brand.substring(1)} $model'
            : model;
        osVersion = 'Android ${info.version.release}';
        if (deviceId == null || deviceId.isEmpty) {
          final rawFp = '${info.manufacturer}_${info.model}_${info.id}';
          final sanitized = rawFp.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '');
          deviceId = 'AND-${sanitized.substring(0, min(28, sanitized.length))}-${_randomHex(8)}';
        }
      }
    } catch (_) {}

    if (deviceId == null || deviceId.isEmpty) {
      deviceId = 'MOB-${DateTime.now().millisecondsSinceEpoch}-${_randomHex(10)}';
    }

    await _storage.write(key: AppConstants.keyDeviceMac, value: deviceId);
    await prefs.setString(AppConstants.keyDeviceMac, deviceId);

    return DeviceDetails(
      macAddress: deviceId,
      deviceName: modelName,
      osType: osVersion,
    );
  }

  String _randomHex(int length) {
    const chars = '0123456789ABCDEF';
    final rand = Random.secure();
    return List.generate(length, (_) => chars[rand.nextInt(chars.length)]).join();
  }
}
