import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminReportsPage extends StatefulWidget {
  const AdminReportsPage({super.key});

  @override
  State<AdminReportsPage> createState() => _AdminReportsPageState();
}

class _AdminReportsPageState extends State<AdminReportsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String issueSearchQuery = '';
  String featureSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  Widget _buildSearchBar({
    required Function(String) onChanged,
    String hint = '',
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: TextField(
        onChanged: onChanged,
        style: GoogleFonts.poppins(color: Colors.black87),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search, color: Colors.grey),
          hintText: hint,
          hintStyle: GoogleFonts.poppins(color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.grey.shade100,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 0,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          "Reports",
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        backgroundColor: Colors.grey.shade50,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.deepPurple.shade100,
          ),
          labelColor: Colors.deepPurple,
          unselectedLabelColor: Colors.grey,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          tabs: const [
            Tab(icon: Icon(Icons.bug_report), text: 'Reported Issues'),
            Tab(icon: Icon(Icons.lightbulb_outline), text: 'Feature Requests'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1300),
          child: TabBarView(
            controller: _tabController,
            children: [
              Column(
                children: [
                  _buildSearchBar(
                    hint: 'Search issues by title or email...',
                    onChanged: (value) =>
                        setState(() => issueSearchQuery = value.toLowerCase()),
                  ),
                  Expanded(
                    child: _ReportIssuesTab(searchQuery: issueSearchQuery),
                  ),
                ],
              ),
              Column(
                children: [
                  _buildSearchBar(
                    hint: 'Search features by title or email...',
                    onChanged: (value) => setState(
                      () => featureSearchQuery = value.toLowerCase(),
                    ),
                  ),
                  Expanded(
                    child: _FeatureSuggestionsTab(
                      searchQuery: featureSearchQuery,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportIssuesTab extends StatelessWidget {
  final String searchQuery;
  const _ReportIssuesTab({this.searchQuery = ''});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reported_issues')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              "Error: ${snapshot.error}",
              style: GoogleFonts.poppins(color: Colors.redAccent),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        final filtered = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final title = (data['title'] ?? '').toLowerCase();
          final email = (data['email'] ?? '').toLowerCase();
          return title.contains(searchQuery) || email.contains(searchQuery);
        }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: Text(
              "No issues found.",
              style: GoogleFonts.poppins(
                color: Colors.grey,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final data = filtered[index].data() as Map<String, dynamic>;
            return _buildReportCard(
              context: context,
              docId: filtered[index].id,
              collection: 'reported_issues',
              title: data['title'] ?? 'Untitled',
              description: data['description'] ?? '',
              email: data['email'] ?? 'Unknown',
              date: data['timestamp']?.toDate(),
              icon: Icons.bug_report,
              color: Colors.redAccent,
            );
          },
        );
      },
    );
  }
}

class _FeatureSuggestionsTab extends StatelessWidget {
  final String searchQuery;
  const _FeatureSuggestionsTab({this.searchQuery = ''});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('feature_suggestions')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              "Error: ${snapshot.error}",
              style: GoogleFonts.poppins(color: Colors.redAccent),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        final filtered = docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final title = (data['title'] ?? '').toLowerCase();
          final email = (data['email'] ?? '').toLowerCase();
          return title.contains(searchQuery) || email.contains(searchQuery);
        }).toList();

        if (filtered.isEmpty) {
          return Center(
            child: Text(
              "No feature suggestions found.",
              style: GoogleFonts.poppins(
                color: Colors.grey,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final data = filtered[index].data() as Map<String, dynamic>;
            return _buildReportCard(
              context: context,
              docId: filtered[index].id,
              collection: 'feature_suggestions',
              title: data['title'] ?? 'Untitled',
              description: data['description'] ?? '',
              email: data['email'] ?? 'Unknown',
              date: data['timestamp']?.toDate(),
              icon: Icons.lightbulb_outline,
              color: Colors.amber,
            );
          },
        );
      },
    );
  }
}

Widget _buildReportCard({
  required BuildContext context,
  required String docId,
  required String collection,
  required String title,
  required String description,
  required String email,
  DateTime? date,
  required IconData icon,
  required Color color,
}) {
  return Card(
    elevation: 3,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    margin: const EdgeInsets.symmetric(vertical: 8),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          email,
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.black45,
                          ),
                        ),
                        if (date != null)
                          Text(
                            date.toString().split(' ')[0],
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.black38,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.message),
                onPressed: () {
                  _openMessageDialog(context, collection, docId, email, title);
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.redAccent),
                onPressed: () async {
                  await FirebaseFirestore.instance
                      .collection(collection)
                      .doc(docId)
                      .delete();
                },
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

void _openMessageDialog(
  BuildContext context,
  String collection,
  String docId,
  String email,
  String title,
) {
  TextEditingController msgCtrl = TextEditingController();

  showDialog(
    context: context,
    builder: (_) => AlertDialog(
      title: Text("Send Message to $email"),
      content: TextField(
        controller: msgCtrl,
        maxLines: 3,
        decoration: const InputDecoration(hintText: 'Enter message'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: () async {
            await FirebaseFirestore.instance.collection('admin_messages').add({
              "email": email,
              "title": title,
              "message": msgCtrl.text,
              "timestamp": FieldValue.serverTimestamp(),
            });
            if (!context.mounted) return;
            Navigator.pop(context);
          },
          child: const Text("Send"),
        ),
      ],
    ),
  );
}
