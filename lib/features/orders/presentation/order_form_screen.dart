import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/orders_controller.dart';
import '../domain/order.dart';
import '../domain/order_status.dart';

class OrderFormScreen extends ConsumerStatefulWidget {
  const OrderFormScreen({super.key, this.order});

  final Order? order;

  @override
  ConsumerState<OrderFormScreen> createState() => _OrderFormScreenState();
}

class _OrderFormScreenState extends ConsumerState<OrderFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _customerController;
  late final TextEditingController _itemController;
  late final TextEditingController _quantityController;
  late final TextEditingController _amountController;
  OrderStatus _status = OrderStatus.pending;
  DateTime? _dueDate;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final order = widget.order;
    _customerController =
        TextEditingController(text: order?.customerName ?? '');
    _itemController = TextEditingController(text: order?.itemName ?? '');
    _quantityController = TextEditingController(
      text: order != null ? order.quantity.toString() : '',
    );
    _amountController = TextEditingController(
      text: order != null ? order.totalAmount.toStringAsFixed(2) : '',
    );
    _status = order?.status ?? OrderStatus.pending;
    _dueDate = order?.dueDate;
  }

  @override
  void dispose() {
    _customerController.dispose();
    _itemController.dispose();
    _quantityController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final initial = _dueDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );

    if (picked != null) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  Future<void> _onSubmit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final quantity = int.tryParse(_quantityController.text.trim()) ?? 1;
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;

    final notifier = ref.read(ordersProvider.notifier);

    if (widget.order == null) {
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final order = Order(
        id: id,
        customerName: _customerController.text.trim(),
        itemName: _itemController.text.trim(),
        quantity: quantity,
        totalAmount: amount,
        status: _status,
        createdAt: DateTime.now(),
        dueDate: _dueDate,
      );
      await notifier.addOrder(order);
    } else {
      final updated = widget.order!.copyWith(
        customerName: _customerController.text.trim(),
        itemName: _itemController.text.trim(),
        quantity: quantity,
        totalAmount: amount,
        status: _status,
        dueDate: _dueDate,
      );
      await notifier.updateOrder(updated);
    }

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
    });
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.order != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Order' : 'Add Order'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _customerController,
                decoration: const InputDecoration(
                  labelText: 'Customer name',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter customer name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _itemController,
                decoration: const InputDecoration(
                  labelText: 'Item',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter item';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Quantity',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter quantity';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Invalid number';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Total amount',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter amount';
                        }
                        if (double.tryParse(value) == null) {
                          return 'Invalid number';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<OrderStatus>(
                value: _status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                ),
                items: OrderStatus.values
                    .map(
                      (status) => DropdownMenuItem<OrderStatus>(
                        value: status,
                        child: Text(status.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _status = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _pickDueDate,
                  icon: const Icon(Icons.date_range_outlined),
                  label: Text(
                    _dueDate == null
                        ? 'Select due date'
                        : '${_dueDate!.day.toString().padLeft(2, '0')}/${_dueDate!.month.toString().padLeft(2, '0')}/${_dueDate!.year}',
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _onSubmit,
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEditing ? 'Save changes' : 'Create order'),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }
}
