import 'package:hive/hive.dart';

part 'order.g.dart';

@HiveType(typeId: 3)
class OrderItem extends HiveObject {
  @HiveField(0)
  late String productId;

  @HiveField(1)
  late String productName;

  @HiveField(2)
  late double price;

  @HiveField(3)
  late int quantity;

  OrderItem({
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
  });

  double get subtotal => price * quantity;
}

@HiveType(typeId: 4)
class Order extends HiveObject {
  @HiveField(0)
  late String id;

  @HiveField(1)
  late DateTime date;

  @HiveField(2)
  late String staffId;

  @HiveField(3)
  late List<OrderItem> items;

  @HiveField(4)
  late double totalAmount;

  Order({
    required this.id,
    required this.date,
    required this.staffId,
    required this.items,
    required this.totalAmount,
  });
}
