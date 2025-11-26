import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/order.dart';
import '../domain/order_status.dart';
import '../infrastructure/fake_orders_api.dart';

final ordersProvider =
    StateNotifierProvider<OrdersController, OrdersState>((ref) {
  final controller = OrdersController();
  controller.loadInitial();
  return controller;
});

class OrdersState {
  final List<Order> orders;
  final bool isLoading;
  final String? error;

  const OrdersState({
    this.orders = const [],
    this.isLoading = false,
    this.error,
  });

  OrdersState copyWith({
    List<Order>? orders,
    bool? isLoading,
    String? error,
  }) {
    return OrdersState(
      orders: orders ?? this.orders,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class OrdersController extends StateNotifier<OrdersState> {
  OrdersController() : super(const OrdersState());

  final _api = FakeOrdersApi();

  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final orders = await _api.fetchOrders();
      orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = state.copyWith(orders: orders, isLoading: false);
    } catch (_) {
      final now = DateTime.now();
      state = state.copyWith(
        orders: [
          Order(
            id: '1',
            customerName: 'Acme Corp',
            itemName: 'Premium Plan',
            quantity: 5,
            totalAmount: 2500,
            status: OrderStatus.pending,
            createdAt: now.subtract(const Duration(days: 1)),
          ),
          Order(
            id: '2',
            customerName: 'Jane Doe',
            itemName: 'Onboarding Package',
            quantity: 2,
            totalAmount: 600,
            status: OrderStatus.processing,
            createdAt: now.subtract(const Duration(hours: 5)),
          ),
          Order(
            id: '3',
            customerName: 'John Smith',
            itemName: 'Consulting Session',
            quantity: 1,
            totalAmount: 150,
            status: OrderStatus.delivered,
            createdAt: now.subtract(const Duration(days: 3)),
          ),
        ],
        isLoading: false,
        error: 'Failed to load from API, showing sample data.',
      );
    }
  }

  Future<void> addOrder(Order order) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final created = await _api.createOrder(order);
      final updated = [...state.orders, created];
      updated.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = state.copyWith(orders: updated, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to create order',
      );
    }
  }

  Future<void> updateOrder(Order updatedOrder) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final saved = await _api.updateOrder(updatedOrder);
      final updated = state.orders
          .map((order) => order.id == saved.id ? saved : order)
          .toList();
      updated.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      state = state.copyWith(orders: updated, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to update order',
      );
    }
  }

  Future<void> deleteOrder(String id) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await _api.deleteOrder(id);
      final updated = state.orders.where((order) => order.id != id).toList();
      state = state.copyWith(orders: updated, isLoading: false);
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to delete order',
      );
    }
  }

  Order? findById(String id) {
    try {
      return state.orders.firstWhere((order) => order.id == id);
    } catch (_) {
      return null;
    }
  }
}
