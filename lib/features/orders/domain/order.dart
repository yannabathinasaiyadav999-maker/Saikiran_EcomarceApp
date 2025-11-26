import 'order_status.dart';

class Order {
  final String id;
  final String customerName;
  final String itemName;
  final int quantity;
  final double totalAmount;
  final OrderStatus status;
  final DateTime createdAt;
  final DateTime? dueDate;

  const Order({
    required this.id,
    required this.customerName,
    required this.itemName,
    required this.quantity,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    this.dueDate,
  });

  Order copyWith({
    String? id,
    String? customerName,
    String? itemName,
    int? quantity,
    double? totalAmount,
    OrderStatus? status,
    DateTime? createdAt,
    DateTime? dueDate,
  }) {
    return Order(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      itemName: itemName ?? this.itemName,
      quantity: quantity ?? this.quantity,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      dueDate: dueDate ?? this.dueDate,
    );
  }
}
