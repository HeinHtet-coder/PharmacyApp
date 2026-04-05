import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/license.dart';

class LicenseProvider with ChangeNotifier {
  late Box<License> _licenseBox;
  License? _currentLicense;
  bool _isLoading = true;
  String? _deviceId;

  License? get currentLicense => _currentLicense;
  bool get isLoading => _isLoading;
  String? get deviceId => _deviceId;

  bool get isLicenseValid {
    if (_currentLicense == null) return false;
    if (!_currentLicense!.isActive) return false;
    return _currentLicense!.expiryDate.isAfter(DateTime.now());
  }

  LicenseProvider() {
    _init();
  }

  Future<void> _init() async {
    _licenseBox = Hive.box<License>('license');
    _currentLicense = _licenseBox.get('active_license');
    _deviceId = await _getDeviceId();
    _isLoading = false;
    notifyListeners();
    
    // Background verification if a license exists
    if (_currentLicense != null) {
      _verifyLicenseWithServer();
    }
  }

  Future<String?> _getDeviceId() async {
    final deviceInfo = DeviceInfoPlugin();
    try {
      if (kIsWeb) {
        final webInfo = await deviceInfo.webBrowserInfo;
        return webInfo.userAgent;
      } else {
        if (Platform.isAndroid) {
          final androidInfo = await deviceInfo.androidInfo;
          return androidInfo.id; // Unique ID for Android
        } else if (Platform.isWindows) {
          final windowsInfo = await deviceInfo.windowsInfo;
          return windowsInfo.deviceId; // Unique ID for Windows
        } else if (Platform.isIOS) {
          final iosInfo = await deviceInfo.iosInfo;
          return iosInfo.identifierForVendor;
        } else if (Platform.isMacOS) {
          final macosInfo = await deviceInfo.macOsInfo;
          return macosInfo.systemGUID;
        }
      }
    } catch (e) {
      debugPrint('Error getting device ID: $e');
    }
    return 'unknown_device_${DateTime.now().millisecondsSinceEpoch}';
  }

  Future<void> _verifyLicenseWithServer() async {
    if (_currentLicense == null) return;
    
    try {
      // Check if Firebase is initialized (this will fail if no google-services.json/options)
      final doc = await FirebaseFirestore.instance.collection('licenses').doc(_currentLicense!.licenseKey).get();
      
      if (doc.exists) {
        final data = doc.data()!;
        final bool isActive = data['isActive'] ?? false;
        final Timestamp expiryTimestamp = data['expiryDate'];
        final DateTime expiryDate = expiryTimestamp.toDate();
        final String? boundDeviceId = data['deviceId'];

        if (!isActive || expiryDate.isBefore(DateTime.now()) || (boundDeviceId != null && boundDeviceId != _deviceId)) {
          _currentLicense!.isActive = false;
          await _currentLicense!.save();
          notifyListeners();
        } else {
          // Update local lastVerified
          _currentLicense!.lastVerified = DateTime.now();
          _currentLicense!.expiryDate = expiryDate;
          await _currentLicense!.save();
        }
      }
    } catch (e) {
      // If offline or Firebase not init, keep current local state but maybe log it
      debugPrint('License server sync failed: $e');
    }
  }

  Future<bool> activateLicense(String key) async {
    try {
      _isLoading = true;
      notifyListeners();

      final doc = await FirebaseFirestore.instance.collection('licenses').doc(key).get();
      
      if (!doc.exists) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final data = doc.data()!;
      final bool isActive = data['isActive'] ?? false;
      final Timestamp expiryTimestamp = data['expiryDate'];
      final DateTime expiryDate = expiryTimestamp.toDate();
      final String? boundDeviceId = data['deviceId'];

      // Check if already bound to another device
      if (boundDeviceId != null && boundDeviceId != _deviceId) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (!isActive || expiryDate.isBefore(DateTime.now())) {
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Update Firestore with device ID if not already bound
      if (boundDeviceId == null) {
        await FirebaseFirestore.instance.collection('licenses').doc(key).update({
          'deviceId': _deviceId,
          'activatedAt': FieldValue.serverTimestamp(),
        });
      }

      final newLicense = License(
        licenseKey: key,
        deviceId: _deviceId,
        expiryDate: expiryDate,
        isActive: true,
        lastVerified: DateTime.now(),
      );

      await _licenseBox.put('active_license', newLicense);
      _currentLicense = newLicense;
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Activation error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
