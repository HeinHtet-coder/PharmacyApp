import 'package:hive/hive.dart';

part 'product.g.dart';

@HiveType(typeId: 1)
class Product extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late String categoryId;

  @HiveField(2)
  late String name;

  @HiveField(3)
  late double price;

  @HiveField(4)
  late int stockQuantity;

  @HiveField(5)
  String? imagePath;

  @HiveField(6)
  String? description;

  @HiveField(7)
  String? barcode;

  @HiveField(8)
  double? costPrice;

  Product({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    required this.stockQuantity,
    this.imagePath,
    this.description = '',
    this.barcode,
    this.costPrice,
  });
}
