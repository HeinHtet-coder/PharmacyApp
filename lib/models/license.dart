import 'package:hive/hive.dart';

part 'license.g.dart';

@HiveType(typeId: 5)
class License extends HiveObject {
  @HiveField(0)
  late String licenseKey;

  @HiveField(1)
  String? deviceId;

  @HiveField(2)
  late DateTime expiryDate;

  @HiveField(3)
  late bool isActive;

  @HiveField(4)
  late DateTime lastVerified;

  License({
    required this.licenseKey,
    this.deviceId,
    required this.expiryDate,
    required this.isActive,
    required this.lastVerified,
  });
}
