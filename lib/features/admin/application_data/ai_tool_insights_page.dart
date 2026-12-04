import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

class AIToolInsightsPage extends StatefulWidget {
  const AIToolInsightsPage({super.key});

  @override
  State<AIToolInsightsPage> createState() => _AIToolInsightsPageState();
}

class _AIToolInsightsPageState extends State<AIToolInsightsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this); // now 3 tabs
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8f9fb),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.black87,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "AI Tool Insights",
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.indigo,
          unselectedLabelColor: Colors.grey,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          indicatorColor: Colors.indigo,
          tabs: const [
            Tab(text: "Face Shape"),
            Tab(text: "Body Shape"),
            Tab(text: "Hairstyle"), // NEW
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1400),
          child: TabBarView(
            controller: _tabController,
            children: const [
              _FaceShapeInsightsTab(),
              _BodyShapeInsightsTab(),
              _HairstyleInsightsTab(), // NEW
            ],
          ),
        ),
      ),
    );
  }
}

//
// ────────────────────────────────
//   FACE SHAPE TAB
// ────────────────────────────────
//
class _FaceShapeInsightsTab extends StatelessWidget {
  const _FaceShapeInsightsTab();

  @override
  Widget build(BuildContext context) {
    return _InsightsContent(
      collection: 'ai_analysis_results',
      titleKey: 'faceShape',
      imageKey: 'imagePath',
      suggestionsKey: 'suggestions',
      timestampKey: 'createdAt',
      statColor: Colors.indigo,
      statTitle: "Total Face Analyses",
      chartTitle: "Face Shape Distribution",
      recentTitle: "Recent Face Analyses",
    );
  }
}

//
// ────────────────────────────────
//   BODY SHAPE TAB
// ────────────────────────────────
//
class _BodyShapeInsightsTab extends StatelessWidget {
  const _BodyShapeInsightsTab();

  @override
  Widget build(BuildContext context) {
    return _InsightsContent(
      collection: 'body_shape_analysis',
      titleKey: 'shape',
      imageKey: 'imageUrl',
      suggestionsKey: 'suggestions',
      timestampKey: 'timestamp',
      statColor: Colors.teal,
      statTitle: "Total Body Analyses",
      chartTitle: "Body Shape Distribution",
      recentTitle: "Recent Body Analyses",
    );
  }
}

//
// ────────────────────────────────
//   HAIRSTYLE TAB (NEW)
// ────────────────────────────────
//
class _HairstyleInsightsTab extends StatelessWidget {
  const _HairstyleInsightsTab();

  @override
  Widget build(BuildContext context) {
    return _InsightsContent(
      collection: 'hairstyle_results',
      titleKey: 'faceShape',
      imageKey: 'imageUrl', // optional field; safe fallback
      suggestionsKey: 'suggestions',
      timestampKey: 'timestamp',
      statColor: Colors.pinkAccent,
      statTitle: "Total Hairstyle Analyses",
      chartTitle: "Hairstyle Distribution",
      recentTitle: "Recent Hairstyle Results",
    );
  }
}

//
// ────────────────────────────────
//   REUSABLE INSIGHTS CONTENT
// ────────────────────────────────
//
class _InsightsContent extends StatelessWidget {
  final String collection;
  final String titleKey;
  final String imageKey;
  final String suggestionsKey;
  final String timestampKey;
  final Color statColor;
  final String statTitle;
  final String chartTitle;
  final String recentTitle;

  const _InsightsContent({
    required this.collection,
    required this.titleKey,
    required this.imageKey,
    required this.suggestionsKey,
    required this.timestampKey,
    required this.statColor,
    required this.statTitle,
    required this.chartTitle,
    required this.recentTitle,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection(collection)
          .orderBy(timestampKey, descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(child: Text("No insights found for $collection."));
        }

        final totalAnalyses = docs.length;
        final Map<String, int> categoryCount = {};

        for (var doc in docs) {
          final data = (doc.data() ?? {}) as Map<String, dynamic>;
          final category = (data[titleKey] ?? 'Unknown').toString();
          categoryCount[category] = (categoryCount[category] ?? 0) + 1;
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatCard(
                title: statTitle,
                value: totalAnalyses.toString(),
                icon: Icons.analytics_outlined,
                color: statColor,
              ),
              const SizedBox(height: 36),

              _ChartCard(
                title: chartTitle,
                child: categoryCount.isEmpty
                    ? const Center(child: Text("No chart data available"))
                    : Column(
                        children: [
                          SizedBox(
                            height: 250,
                            child: PieChart(
                              PieChartData(
                                sectionsSpace: 3,
                                centerSpaceRadius: 40,
                                sections: categoryCount.entries.map((e) {
                                  final color =
                                      Colors.primaries[categoryCount.keys
                                              .toList()
                                              .indexOf(e.key) %
                                          Colors.primaries.length];
                                  return PieChartSectionData(
                                    value: e.value.toDouble(),
                                    title:
                                        "${((e.value / totalAnalyses) * 100).toStringAsFixed(1)}%",
                                    color: color,
                                    radius: 60,
                                    titleStyle: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 6,
                            children: categoryCount.entries.map((e) {
                              final color =
                                  Colors.primaries[categoryCount.keys
                                          .toList()
                                          .indexOf(e.key) %
                                      Colors.primaries.length];
                              return Chip(
                                backgroundColor: color.withValues(alpha: 0.15),
                                avatar: CircleAvatar(
                                  backgroundColor: color,
                                  radius: 6,
                                ),
                                label: Text(
                                  e.key,
                                  style: GoogleFonts.poppins(fontSize: 12),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 36),

              _ChartCard(
                title: recentTitle,
                child: Column(
                  children: docs.take(10).map((doc) {
                    final data = (doc.data() ?? {}) as Map<String, dynamic>;
                    final category = (data[titleKey] ?? 'Unknown').toString();
                    final suggestions = (data[suggestionsKey] ?? '').toString();
                    final imagePath = (data[imageKey] ?? '').toString();
                    final timestamp = data[timestampKey];
                    final formattedDate = timestamp is Timestamp
                        ? DateFormat(
                            'MMM d, yyyy • h:mm a',
                          ).format(timestamp.toDate())
                        : timestamp.toString();

                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 1,
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: _buildImagePreview(imagePath),
                        ),
                        title: Text(
                          category,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestions.length > 80
                                  ? "${suggestions.substring(0, 80)}..."
                                  : suggestions,
                              style: GoogleFonts.poppins(
                                fontSize: 12,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              formattedDate,
                              style: GoogleFonts.poppins(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

//
// ────────────────────────────────
//   COMMON COMPONENTS
// ────────────────────────────────
//
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 120,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.9), color.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.symmetric(vertical: 12),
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
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

//
// ────────────────────────────────
//   IMAGE HELPER
// ────────────────────────────────
//
Widget _buildImagePreview(String imagePath) {
  if (imagePath.isEmpty) {
    return const CircleAvatar(
      backgroundColor: Colors.indigoAccent,
      child: Icon(Icons.image, color: Colors.white),
    );
  }

  if (imagePath.startsWith('http')) {
    return Image.network(
      imagePath,
      width: 50,
      height: 50,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const Icon(Icons.broken_image, size: 40),
    );
  }

  try {
    final file = File(imagePath);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: 50,
        height: 50,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image, size: 40),
      );
    } else {
      return const Icon(Icons.image_not_supported, size: 40);
    }
  } catch (e) {
    return const Icon(Icons.image_not_supported, size: 40);
  }
}
