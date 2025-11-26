import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/order.dart';
import '../domain/order_status.dart';

class FakeOrdersApi {
  FakeOrdersApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _baseUrl = 'https://jsonplaceholder.typicode.com';

  Future<List<Order>> fetchOrders() async {
    final uri = Uri.parse('$_baseUrl/posts?_limit=10');
    final response = await _client.get(uri);

    if (response.statusCode != 200) {
      throw Exception('Failed to fetch orders');
    }

    final List<dynamic> data = json.decode(response.body) as List<dynamic>;
    return data
        .map((raw) => _orderFromJson(raw as Map<String, dynamic>))
        .toList();
  }

  Future<Order> createOrder(Order order) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));

    try {
      final uri = Uri.parse('$_baseUrl/posts');
      await _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'title': order.itemName,
          'body': order.customerName,
          'userId': 1,
        }),
      );
    } catch (_) {
      // Ignore network errors for this fake implementation
    }

    return order;
  }

  Future<Order> updateOrder(Order order) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));

    try {
      final uri = Uri.parse('$_baseUrl/posts/${order.id}');
      await _client.put(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'title': order.itemName,
          'body': order.customerName,
        }),
      );
    } catch (_) {}

    return order;
  }

  Future<void> deleteOrder(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));

    try {
      final uri = Uri.parse('$_baseUrl/posts/$id');
      await _client.delete(uri);
    } catch (_) {}
  }

  Order _orderFromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? '').toString();
    final userId = json['userId'] as int? ?? 1;
    final title = json['title'] as String? ?? 'Order #$id';

    final hash = id.hashCode;
    final quantity = (hash % 5) + 1;
    final totalAmount = 99.0 + (hash % 7) * 50;
    final statusIndex = hash.abs() % OrderStatus.values.length;
    final status = OrderStatus.values[statusIndex];
    final createdAt = DateTime.now().subtract(Duration(days: hash.abs() % 10));

    return Order(
      id: id,
      customerName: 'Customer $userId',
      itemName: title,
      quantity: quantity,
      totalAmount: totalAmount,
      status: status,
      createdAt: createdAt,
    );
  }
}
