import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  int _rowsPerPage = PaginatedDataTable.defaultRowsPerPage;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F6FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Customer Users",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1800),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('role', isEqualTo: 'customer')
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text(
                    "No users found.",
                    style: TextStyle(color: Colors.grey),
                  ),
                );
              }

              final data = snapshot.data!.docs;
              final userDataSource = UserDataSource(data, context);

              return SingleChildScrollView(
                child: Container(
                  margin: const EdgeInsets.all(14),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: PaginatedDataTable(
                    columnSpacing: 24,
                    header: Text(
                      'Customer Users Table',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Colors.deepPurple,
                      ),
                    ),
                    columns: const [
                      DataColumn(label: Text('Name')),
                      DataColumn(label: Text('Email')),
                      DataColumn(label: Text('Role')),
                      DataColumn(label: Text('Joined At')),
                      DataColumn(label: Text('Actions')),
                    ],
                    source: userDataSource,
                    rowsPerPage: _rowsPerPage,
                    availableRowsPerPage: const [5, 10, 20],
                    onRowsPerPageChanged: (value) {
                      setState(() => _rowsPerPage = value ?? 5);
                    },
                    // ignore: deprecated_member_use
                    dataRowHeight: 50,
                    headingRowColor: WidgetStateProperty.all(
                      Colors.deepPurple.shade50,
                    ),

                    dividerThickness: 0.6,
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

class UserDataSource extends DataTableSource {
  final List<QueryDocumentSnapshot> users;
  final BuildContext context;

  UserDataSource(this.users, this.context);

  T getField<T>(QueryDocumentSnapshot doc, String field, T defaultValue) {
    final data = doc.data() as Map<String, dynamic>;
    return data.containsKey(field) ? data[field] as T : defaultValue;
  }

  Future<void> approveUser(String userId) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'approved': true,
      });
      notifyListeners();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User approved successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error approving user: $e')));
      }
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(userId).delete();
      notifyListeners();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('User deleted successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error deleting user: $e')));
      }
    }
  }

  @override
  DataRow? getRow(int index) {
    if (index >= users.length) return null;

    final user = users[index];
    final userId = user.id;

    final name = getField(user, 'displayName', '-');
    final email = getField(user, 'email', '-');
    final role = getField(user, 'role', '-');
    final createdAt = getField<Timestamp?>(user, 'createdAt', null);
    final approved = getField<bool>(user, 'approved', false);

    return DataRow(
      cells: [
        DataCell(Text(name, style: GoogleFonts.poppins())),
        DataCell(Text(email, style: GoogleFonts.poppins())),
        DataCell(Text(role, style: GoogleFonts.poppins())),
        DataCell(
          Text(
            createdAt != null
                ? createdAt.toDate().toString().split(' ')[0]
                : '-',
            style: GoogleFonts.poppins(),
          ),
        ),
        DataCell(
          Row(
            children: [
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: const Text('Approve'),
                onPressed: approved ? null : () => approveUser(userId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: approved
                      ? Colors.green.shade500
                      : Colors.grey.shade400,
                  foregroundColor: Colors.white,
                  textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('Delete'),
                onPressed: () => deleteUser(userId),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  foregroundColor: Colors.white,
                  textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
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
  int get rowCount => users.length;
  @override
  int get selectedRowCount => 0;
}
