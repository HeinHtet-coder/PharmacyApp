import 'package:hive/hive.dart';

part 'staff.g.dart';

@HiveType(typeId: 2)
class Staff extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String name;

  @HiveField(2)
  late String role; // e.g., 'Admin', 'Pharmacist', 'Cashier'

  @HiveField(3)
  late String pin; // 4-digit PIN for login

  Staff({
    required this.id,
    required this.name,
    required this.role,
    required this.pin,
  });
}
