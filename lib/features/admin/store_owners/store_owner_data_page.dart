import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class StoreOwnerDataPage extends StatefulWidget {
  const StoreOwnerDataPage({super.key});

  @override
  State<StoreOwnerDataPage> createState() => _StoreOwnerDataPageState();
}

class _StoreOwnerDataPageState extends State<StoreOwnerDataPage> {
  int _rowsPerPage = PaginatedDataTable.defaultRowsPerPage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1800),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('shops').snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Center(
                  child: Text(
                    "No shop owners found.",
                    style: GoogleFonts.poppins(color: Colors.black54),
                  ),
                );
              }

              final data = snapshot.data!.docs;
              final shopOwnerDataSource = ShopOwnerDataSource(data, context);

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: PaginatedDataTable(
                    header: Text(
                      'Shop Owners Table',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    columns: const [
                      DataColumn(label: Text('Name')),
                      DataColumn(label: Text('Email')),
                      DataColumn(label: Text('Shop Name')),
                      DataColumn(label: Text('Joined At')),
                      DataColumn(label: Text('Actions')),
                    ],
                    source: shopOwnerDataSource,
                    rowsPerPage: _rowsPerPage,
                    availableRowsPerPage: const [5, 10, 20],
                    onRowsPerPageChanged: (value) {
                      setState(() => _rowsPerPage = value ?? 5);
                    },
                    columnSpacing: 16,
                    horizontalMargin: 16,
                    // ignore: deprecated_member_use
                    dataRowHeight: 70,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class ShopOwnerDataSource extends DataTableSource {
  final List<QueryDocumentSnapshot> shopOwners;
  final BuildContext context;

  ShopOwnerDataSource(this.shopOwners, this.context);

  T getField<T>(QueryDocumentSnapshot doc, String field, T defaultValue) {
    final data = doc.data() as Map<String, dynamic>;
    return data.containsKey(field) ? data[field] as T : defaultValue;
  }

  Future<void> approveShopOwner(String id) async {
    try {
      await FirebaseFirestore.instance.collection('shops').doc(id).update({
        'approved': true,
      });
      notifyListeners();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shop owner approved successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error approving shop owner: $e')));
    }
  }

  Future<void> deleteShopOwner(String id) async {
    try {
      await FirebaseFirestore.instance.collection('shops').doc(id).delete();
      notifyListeners();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shop owner deleted successfully')),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting shop owner: $e')));
    }
  }

  @override
  DataRow? getRow(int index) {
    if (index >= shopOwners.length) return null;

    final owner = shopOwners[index];
    final ownerId = owner.id;

    final name = getField(owner, 'name', '-');
    final email = getField(owner, 'email', '-');
    final shopName = getField(owner, 'shop', '-');
    final createdAt = owner['createdAt']; // dynamic
    final approved = getField<bool>(owner, 'approved', false);

    String formatCreatedAt(dynamic createdAt) {
      if (createdAt == null) return '-';
      if (createdAt is Timestamp) {
        return createdAt.toDate().toString().split(' ')[0];
      }
      if (createdAt is String) return createdAt.split(' ')[0];
      return '-';
    }

    return DataRow(
      cells: [
        DataCell(Text(name, style: GoogleFonts.poppins())),
        DataCell(Text(email, style: GoogleFonts.poppins())),
        DataCell(Text(shopName, style: GoogleFonts.poppins())),
        DataCell(
          Text(formatCreatedAt(createdAt), style: GoogleFonts.poppins()),
        ),
        DataCell(
          Row(
            children: [
              if (!approved)
                ElevatedButton(
                  onPressed: () => approveShopOwner(ownerId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                  ),
                  child: Text(
                    'Approve',
                    style: GoogleFonts.poppins(color: Colors.white),
                  ),
                ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => deleteShopOwner(ownerId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                child: Text(
                  'Delete',
                  style: GoogleFonts.poppins(color: Colors.white),
                ),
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
  int get rowCount => shopOwners.length;
  @override
  int get selectedRowCount => 0;
}
