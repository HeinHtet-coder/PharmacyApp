import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../models/staff.dart';
import 'package:uuid/uuid.dart';

class StaffProvider with ChangeNotifier {
  final Box<Staff> _staffBox = Hive.box<Staff>('staff');

  List<Staff> get staff => _staffBox.values.toList();

  Future<void> addStaff(String name, String role, String pin) async {
    final newStaff = Staff(
      id: const Uuid().v4(),
      name: name,
      role: role,
      pin: pin,
    );
    await _staffBox.put(newStaff.id, newStaff);
    notifyListeners();
  }

  Future<void> updateStaff(String id, String name, String role, String pin) async {
    try {
      final staff = _staffBox.values.firstWhere((s) => s.id == id);
      staff.name = name;
      staff.role = role;
      staff.pin = pin;
      await staff.save();
      notifyListeners();
    } catch (e) {
      // Staff not found
    }
  }

  Future<void> deleteStaff(String id) async {
    await _staffBox.delete(id);
    notifyListeners();
  }
}
