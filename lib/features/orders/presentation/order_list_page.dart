import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';

import '../application/orders_controller.dart';
import '../domain/order.dart';
import '../domain/order_status.dart';
import 'order_form_screen.dart';

class OrderListPage extends ConsumerStatefulWidget {
  const OrderListPage({super.key});

  @override
  ConsumerState<OrderListPage> createState() => _OrderListPageState();
}

class _OrderListPageState extends ConsumerState<OrderListPage> {
  OrderStatus? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(ordersProvider);
    final dateFormat = DateFormat('dd MMM yyyy');
    final isWideScreen = MediaQuery.of(context).size.width >= 900;

    final orders = _selectedStatus == null
        ? state.orders
        : state.orders.where((order) => order.status == _selectedStatus).toList();

    final totalOrders = state.orders.length;
    final pendingCount = state.orders.where((o) => o.status == OrderStatus.pending).length;
    final processingCount = state.orders.where((o) => o.status == OrderStatus.processing).length;
    final shippedCount = state.orders.where((o) => o.status == OrderStatus.shipped).length;
    final deliveredCount = state.orders.where((o) => o.status == OrderStatus.delivered).length;
    final cancelledCount = state.orders.where((o) => o.status == OrderStatus.cancelled).length;

    final sortedByDate = [...state.orders]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final lastThreeOrders = sortedByDate.take(3).toList();

    final messages = [
      const _DashboardMessage(
        sender: 'Buyer',
        time: '10:24 AM',
        preview: 'Hi, is this product available in size M?',
        isBuyer: true,
      ),
      const _DashboardMessage(
        sender: 'Seller',
        time: '10:25 AM',
        preview: 'Yes, it\'s available. We can ship it today.',
        isBuyer: false,
      ),
      const _DashboardMessage(
        sender: 'Buyer',
        time: '10:27 AM',
        preview: 'Great! Can you confirm the delivery date?',
        isBuyer: true,
      ),
      const _DashboardMessage(
        sender: 'Seller',
        time: '10:28 AM',
        preview: 'Estimated delivery is within 3–4 business days.',
        isBuyer: false,
      ),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: theme.colorScheme.onSurface,
        title: const Text('Orders dashboard'),
        leading: Builder(
          builder: (context) {
            return IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            );
          },
        ),
        actions: [
          if (!isWideScreen)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'Add order',
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const OrderFormScreen(),
                  ),
                );
              },
            ),
        ],
      ),
      drawer: const _DashboardDrawer(),
      floatingActionButton: isWideScreen
          ? FloatingActionButton.extended(
              onPressed: () async {
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const OrderFormScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Order'),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              _PerformanceSection(
                totalOrders: totalOrders,
                pending: pendingCount,
                processing: processingCount,
                shipped: shippedCount,
                delivered: deliveredCount,
                cancelled: cancelledCount,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<OrderStatus?>(
                      value: _selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Filter by status',
                      ),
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
                      onChanged: (value) {
                        setState(() {
                          _selectedStatus = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final isWideContent = constraints.maxWidth >= 900;

                  if (state.orders.isEmpty) {
                    return const Center(
                      child: Text('No orders yet'),
                    );
                  }

                  final ordersList = _OrdersListView(
                    orders: orders,
                    dateFormat: dateFormat,
                    onEdit: (order) async {
                      await Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => OrderFormScreen(order: order),
                        ),
                      );
                    },
                    onDelete: _confirmDelete,
                  );

                  if (isWideContent) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: ordersList),
                        const SizedBox(width: 16),
                        SizedBox(
                          width: 320,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _LastOrdersCard(
                                orders: lastThreeOrders,
                                dateFormat: dateFormat,
                              ),
                              const SizedBox(height: 16),
                              _MessageCenterCard(messages: messages),
                            ],
                          ),
                        ),
                      ],
                    );
                  } else {
                    return Column(
                      children: [
                        ordersList,
                        const SizedBox(height: 16),
                        _LastOrdersCard(
                          orders: lastThreeOrders,
                          dateFormat: dateFormat,
                        ),
                        const SizedBox(height: 16),
                        _MessageCenterCard(messages: messages),
                      ],
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Order order) async {
    final theme = Theme.of(context);
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete order'),
          content: Text('Delete order for ${order.customerName}?'),
          actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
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

/* ----------------------------- Small reusable widgets ----------------------------- */

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final OrderStatus status;

  Color _backgroundColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    switch (status) {
      case OrderStatus.pending:
        return colorScheme.surfaceVariant;
      case OrderStatus.processing:
        return Colors.blueAccent.withOpacity(0.08);
      case OrderStatus.shipped:
        return Colors.orangeAccent.withOpacity(0.08);
      case OrderStatus.delivered:
        return Colors.green.withOpacity(0.08);
      case OrderStatus.cancelled:
        return Colors.redAccent.withOpacity(0.08);
    }
  }

  Color _foregroundColor(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    switch (status) {
      case OrderStatus.pending:
        return colorScheme.onSurfaceVariant;
      case OrderStatus.processing:
        return Colors.blueAccent;
      case OrderStatus.shipped:
        return Colors.orangeAccent;
      case OrderStatus.delivered:
        return Colors.green;
      case OrderStatus.cancelled:
        return Colors.redAccent;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bg = _backgroundColor(context);
    final fg = _foregroundColor(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(
        status.label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _DashboardDrawer extends StatelessWidget {
  const _DashboardDrawer();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.shopping_bag_rounded, size: 20, color: theme.colorScheme.primary),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Menu',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ListTile(leading: const Icon(Icons.show_chart_rounded), title: const Text('Performance'), onTap: () => Navigator.of(context).pop()),
                  ListTile(leading: const Icon(Icons.mail_outline_rounded), title: const Text('Message Center'), onTap: () => Navigator.of(context).pop()),
                  ListTile(leading: const Icon(Icons.history_rounded), title: const Text('Last three orders'), onTap: () => Navigator.of(context).pop()),
                ],
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.logout_rounded, color: theme.colorScheme.error),
              title: Text('Logout', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.of(context).pop();
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/* ----------------------------- Performance Section (Pie + KPIs) ----------------------------- */

class _PerformanceSection extends StatelessWidget {
  const _PerformanceSection({
    required this.totalOrders,
    required this.pending,
    required this.processing,
    required this.shipped,
    required this.delivered,
    required this.cancelled,
  });

  final int totalOrders;
  final int pending;
  final int processing;
  final int shipped;
  final int delivered;

  final int cancelled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasData = totalOrders > 0;

    final slices = <_StatusSlice>[
      _StatusSlice('Pending', pending, const Color(0xFFB39DDB)),
      _StatusSlice('Processing', processing, const Color(0xFF80CBC4)),
      _StatusSlice('Shipped', shipped, const Color(0xFFFFF59D)),
      _StatusSlice('Delivered', delivered, const Color(0xFFA5D6A7)),
      _StatusSlice('Cancelled', cancelled, const Color(0xFFEF9A9A)),
    ].where((s) => s.value > 0).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 8))],
      ),
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth > 600;

          final chart = SizedBox(
            height: 200,
            child: hasData && slices.isNotEmpty
                ? PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 40,
                      borderData: FlBorderData(show: false),
                      sections: [
                        for (final slice in slices)
                          PieChartSectionData(
                            color: slice.color,
                            value: slice.value.toDouble(),
                            title: '${((slice.value / totalOrders) * 100).round()}%',
                            radius: 60,
                            titleStyle: theme.textTheme.bodySmall?.copyWith(color: Colors.black87, fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                  )
                : Center(child: Text('No orders yet', style: theme.textTheme.bodyMedium)),
          );

          final kpis = Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _KpiCard(label: 'Total Orders', value: totalOrders.toString()),
              _KpiCard(label: 'Pending', value: pending.toString()),
              _KpiCard(label: 'Delivered', value: delivered.toString()),
              _KpiCard(label: 'Cancelled', value: cancelled.toString()),
            ],
          );

          if (isWide) {
            return Row(children: [Expanded(child: chart), const SizedBox(width: 24), Expanded(child: kpis)]);
          } else {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [chart, const SizedBox(height: 16), kpis]);
          }
        },
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 140,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(label, style: theme.textTheme.bodySmall?.copyWith(color: theme.textTheme.bodySmall?.color?.withOpacity(0.7))),
        const SizedBox(height: 6),
        Text(value, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _StatusSlice {
  _StatusSlice(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

/* ----------------------------- Orders list ----------------------------- */

class _OrdersListView extends StatelessWidget {
  const _OrdersListView({required this.orders, required this.dateFormat, required this.onEdit, required this.onDelete});

  final List<Order> orders;
  final DateFormat dateFormat;
  final void Function(Order) onEdit;
  final void Function(Order) onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final order in orders)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              elevation: 1.5,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(order.customerName, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(order.itemName, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text('Qty: ${order.quantity} · Total: ${order.totalAmount.toStringAsFixed(2)}'),
                      const SizedBox(height: 4),
                      Text('Created: ${dateFormat.format(order.createdAt)}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7))),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    _StatusChip(status: order.status),
                    const SizedBox(height: 8),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => onEdit(order)),
                      IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => onDelete(order)),
                    ]),
                  ]),
                ]),
              ),
            ),
          ),
      ],
    );
  }
}

/* ----------------------------- Last orders card ----------------------------- */

class _LastOrdersCard extends StatelessWidget {
  const _LastOrdersCard({required this.orders, required this.dateFormat});

  final List<Order> orders;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(20), boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 14, offset: const Offset(0, 6)),
      ]),
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text('Last three orders', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        if (orders.isEmpty)
          Text('No recent orders', style: theme.textTheme.bodyMedium)
        else
          ...orders.map((o) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.customerName, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('${o.itemName} · Qty: ${o.quantity}', style: theme.textTheme.bodySmall),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('\u20B9${o.totalAmount.toStringAsFixed(2)}', style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 4),
                  _StatusChip(status: o.status),
                  const SizedBox(height: 4),
                  Text(dateFormat.format(o.createdAt), style: theme.textTheme.bodySmall?.copyWith(color: theme.textTheme.bodySmall?.color?.withOpacity(0.6))),
                ]),
              ]),
            );
          }).toList(),
      ]),
    );
  }
}

/* ----------------------------- Message center ----------------------------- */

class _MessageCenterCard extends StatefulWidget {
  const _MessageCenterCard({required this.messages});

  final List<_DashboardMessage> messages;

  @override
  State<_MessageCenterCard> createState() => _MessageCenterCardState();
}

class _MessageCenterCardState extends State<_MessageCenterCard> {
  late final TextEditingController _messageController;
  late List<_DashboardMessage> _localMessages;

  @override
  void initState() {
    super.initState();
    _messageController = TextEditingController();
    _localMessages = List<_DashboardMessage>.of(widget.messages);
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final now = TimeOfDay.now();
    final formattedTime = now.format(context);

    setState(() {
      _localMessages.add(
        _DashboardMessage(
          sender: 'Buyer',
          time: formattedTime,
          preview: text,
          isBuyer: true,
        ),
      );
    });

    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.9), borderRadius: BorderRadius.circular(20), boxShadow: [
        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 14, offset: const Offset(0, 6)),
      ]),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Message center',
            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            'Buyer and seller conversation preview',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.textTheme.bodySmall?.color?.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 12),
          if (_localMessages.isEmpty)
            Text('No new messages', style: theme.textTheme.bodyMedium)
          else
            ..._localMessages.map((m) {
              final isBuyer = m.isBuyer;
              final bubbleColor = isBuyer
                  ? theme.colorScheme.surfaceVariant.withOpacity(0.8)
                  : theme.colorScheme.primary;
              final textColor = isBuyer
                  ? theme.textTheme.bodySmall?.color
                  : Colors.white;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Align(
                  alignment:
                      isBuyer ? Alignment.centerLeft : Alignment.centerRight,
                  child: Column(
                    crossAxisAlignment: isBuyer
                        ? CrossAxisAlignment.start
                        : CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        m.sender,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: theme.textTheme.bodySmall?.color
                              ?.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        constraints:
                            const BoxConstraints(maxWidth: 260),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: bubbleColor,
                          borderRadius: BorderRadius.only(
                            topLeft: const Radius.circular(16),
                            topRight: const Radius.circular(16),
                            bottomLeft: Radius.circular(
                              isBuyer ? 4 : 16,
                            ),
                            bottomRight: Radius.circular(
                              isBuyer ? 16 : 4,
                            ),
                          ),
                        ),
                        child: Text(
                          m.preview,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: textColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.time,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color
                              ?.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            onSubmitted: (_) => _handleSend(),
            decoration: InputDecoration(
              hintText: 'Type a message...',
              prefixIcon: const Icon(Icons.message_outlined),
              suffixIcon: IconButton(
                icon: const Icon(Icons.send_rounded),
                color: theme.colorScheme.primary,
                onPressed: _handleSend,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: theme.colorScheme.outline.withOpacity(0.4),
                ),
              ),
            ),
            minLines: 1,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

class _DashboardMessage {
  const _DashboardMessage({
    required this.sender,
    required this.time,
    required this.preview,
    required this.isBuyer,
  });
  final String sender;
  final String time;
  final String preview;
  final bool isBuyer;
}

