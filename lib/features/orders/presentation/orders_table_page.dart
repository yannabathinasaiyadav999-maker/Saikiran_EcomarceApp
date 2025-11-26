import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../application/orders_controller.dart';
import '../domain/order_status.dart';
import 'order_form_screen.dart';

class OrdersTablePage extends ConsumerStatefulWidget {
  const OrdersTablePage({super.key});

  @override
  ConsumerState<OrdersTablePage> createState() => _OrdersTablePageState();
}

class _OrdersTablePageState extends ConsumerState<OrdersTablePage> {
  OrderStatus? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ordersProvider);
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd MMM yyyy');

    final orders = _selectedStatus == null
        ? state.orders
        : state.orders
            .where((order) => order.status == _selectedStatus)
            .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders Table'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Orders (${orders.length})',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: 16),
                DropdownButton<OrderStatus?>(
                  value: _selectedStatus,
                  hint: const Text('Filter by status'),
                  onChanged: (value) {
                    setState(() {
                      _selectedStatus = value;
                    });
                  },
                  items: [
                    const DropdownMenuItem<OrderStatus?>(
                      value: null,
                      child: Text('All'),
                    ),
                    ...OrderStatus.values.map(
                      (status) => DropdownMenuItem<OrderStatus?>(
                        value: status,
                        child: Text(status.label),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Customer Name')),
                      DataColumn(label: Text('Item')),
                      DataColumn(label: Text('Qty')),
                      DataColumn(label: Text('Total')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Date')),
                      DataColumn(label: Text('Actions')),
                    ],
                    rows: [
                      for (final order in orders)
                        DataRow(
                          cells: [
                            DataCell(Text(order.customerName)),
                            DataCell(Text(order.itemName)),
                            DataCell(Text(order.quantity.toString())),
                            DataCell(
                              Text('₹${order.totalAmount.toStringAsFixed(2)}'),
                            ),
                            DataCell(Text(order.status.label)),
                            DataCell(Text(dateFormat.format(order.createdAt))),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined),
                                    tooltip: 'Edit',
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => OrderFormScreen(
                                            order: order,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  IconButton(
                                    icon:
                                        const Icon(Icons.delete_outline_rounded),
                                    tooltip: 'Delete',
                                    onPressed: () {
                                      _confirmDelete(order);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add order'),
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const OrderFormScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(order) async {
    final theme = Theme.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete order'),
          content: Text('Delete order for ${order.customerName}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (result == true) {
      ref.read(ordersProvider.notifier).deleteOrder(order.id);
    }
  }
}
