import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  String searchQuery = '';
  String selectedStatus = 'all';
  int _rowsPerPage = PaginatedDataTable.defaultRowsPerPage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        actions: [
          //  Search Bar
          SizedBox(
            width: 200,
            child: TextField(
              onChanged: (value) =>
                  setState(() => searchQuery = value.toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search ',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                contentPadding: EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          ),
          const SizedBox(width: 40),

          //  Filter Dropdown
          DropdownButton<String>(
            value: selectedStatus,
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All')),
              DropdownMenuItem(value: 'pending', child: Text('Pending')),
              DropdownMenuItem(value: 'shipped', child: Text('Shipped')),
              DropdownMenuItem(value: 'delivered', child: Text('Delivered')),
              DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
            ],
            onChanged: (value) => setState(() => selectedStatus = value!),
          ),
          const SizedBox(width: 26),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1300),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('orders')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No orders found."));
              }

              var orders = snapshot.data!.docs;

              //  Filter by search
              if (searchQuery.isNotEmpty) {
                orders = orders.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final orderId = doc.id.toLowerCase();
                  final userId = (data['userId'] ?? '')
                      .toString()
                      .toLowerCase();
                  final shopId = (data['shopId'] ?? '')
                      .toString()
                      .toLowerCase();
                  return orderId.contains(searchQuery) ||
                      userId.contains(searchQuery) ||
                      shopId.contains(searchQuery);
                }).toList();
              }

              //  Filter by status
              if (selectedStatus != 'all') {
                orders = orders.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return (data['status'] ?? '').toString().toLowerCase() ==
                      selectedStatus;
                }).toList();
              }

              final orderDataSource = OrderDataSource(orders, context);

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: PaginatedDataTable(
                  columnSpacing: 24,

                  header: const Text('Orders Table'),
                  columns: const [
                    DataColumn(label: Text('Order ID')),
                    DataColumn(label: Text('User ID')),
                    DataColumn(label: Text('User Number')),
                    DataColumn(label: Text('Total')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Payment Method')),
                    DataColumn(label: Text('Created At')),
                    DataColumn(label: Text('Actions')),
                  ],
                  source: orderDataSource,
                  rowsPerPage: _rowsPerPage,
                  availableRowsPerPage: const [5, 10, 20],
                  onRowsPerPageChanged: (value) {
                    setState(() => _rowsPerPage = value ?? 5);
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class OrderDataSource extends DataTableSource {
  final List<QueryDocumentSnapshot> orders;
  final BuildContext context;

  OrderDataSource(this.orders, this.context);

  // Safe field getter
  T getField<T>(QueryDocumentSnapshot doc, String field, T defaultValue) {
    final data = doc.data() as Map<String, dynamic>;
    if (!data.containsKey(field) || data[field] == null) return defaultValue;
    final value = data[field];
    if (value is T) return value;
    if (T == double && value is int) return value.toDouble() as T;
    if (T == int && value is double) return value.toInt() as T;
    return defaultValue;
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).update(
        {'status': newStatus},
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Status changed to $newStatus')));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> deleteOrder(String orderId) async {
    try {
      await FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .delete();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order deleted successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting order: $e')));
    }
  }

  @override
  DataRow? getRow(int index) {
    if (index >= orders.length) return null;

    final order = orders[index];
    final orderId = order.id;
    final userId = getField(order, 'userId', '-');
    final phoneNum = getField(order, 'userPhone', '-');
    // pricing might be null or not a map
    final pricing = order.data().toString().contains('pricing')
        ? order['pricing'] as Map<String, dynamic>?
        : null;

    final total = pricing != null && pricing['total'] != null
        ? (pricing['total'] as num).toDouble()
        : 0.0;

    final status = getField(order, 'status', '-');
    final paymentMethod = getField(order, 'paymentMethod', '-');
    final createdAt = getField<Timestamp?>(order, 'createdAt', null);
    return DataRow(
      cells: [
        DataCell(Text(orderId)),
        DataCell(Text(userId)),
        DataCell(Text(phoneNum)),
        DataCell(Text('₹${total.toStringAsFixed(2)}')),
        DataCell(Text(status.toString().toUpperCase())),
        DataCell(Text(paymentMethod)),
        DataCell(
          Text(
            createdAt != null
                ? createdAt.toDate().toString().split(' ')[0]
                : '-',
          ),
        ),
        DataCell(
          Row(
            children: [
              //  Change Status Button
              PopupMenuButton<String>(
                icon: const Icon(Icons.edit, color: Colors.blue),
                onSelected: (value) => updateOrderStatus(orderId, value),
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'pending', child: Text('Pending')),
                  PopupMenuItem(value: 'shipped', child: Text('Shipped')),
                  PopupMenuItem(value: 'delivered', child: Text('Delivered')),
                  PopupMenuItem(value: 'cancelled', child: Text('Cancelled')),
                ],
              ),
              const SizedBox(width: 8),
              //  Delete Button
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => deleteOrder(orderId),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => orders.length;

  @override
  int get selectedRowCount => 0;
}
