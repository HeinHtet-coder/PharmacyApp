import 'package:flutter/material.dart';
import '../models/staff.dart';
import 'staff_provider.dart';

class AuthProvider with ChangeNotifier {
  StaffProvider _staffProvider;
  Staff? _currentUser;

  AuthProvider({required StaffProvider staffProvider})
      : _staffProvider = staffProvider;

  Staff? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isAdmin => _currentUser?.role == 'Admin';

  void updateStaffProvider(StaffProvider staffProvider) {
    _staffProvider = staffProvider;
  }

  /// Attempts to log in with the given Staff ID and PIN.
  /// Returns null if successful, or an error message if failed.
  String? login(String staffId, String pin) {
    try {
      final staff = _staffProvider.staff.firstWhere((s) => s.id == staffId);
      if (staff.pin == pin) {
        _currentUser = staff;
        notifyListeners();
        return null; // Success
      } else {
        return 'error_incorrect_pin';
      }
    } catch (e) {
      return 'error_user_not_found';
    }
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}
