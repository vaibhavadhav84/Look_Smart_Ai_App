import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int totalUsers = 0;
  int totalShops = 0;
  int totalOrders = 0;
  int totalAIAnalyses = 0;

  List<FlSpot> userGrowthData = [];
  List<BarChartGroupData> salesData = [];

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    final firestore = FirebaseFirestore.instance;

    try {
      final usersSnapshot = await firestore.collection('users').get();
      final shopsSnapshot = await firestore.collection('shops').get();
      final ordersSnapshot = await firestore.collection('orders').get();

      final aiSnapshot1 = await firestore
          .collection('ai_analysis_results')
          .get();
      final aiSnapshot2 = await firestore
          .collection('body_shape_analysis')
          .get();
      final aiSnapshot3 = await firestore.collection('hairstyle_results').get();

      final now = DateTime.now();
      final List<int> monthlyUserCounts = List.filled(6, 0);
      final List<int> monthlySalesCounts = List.filled(6, 0);

      // ---- User Growth ----
      for (var user in usersSnapshot.docs) {
        final data = user.data();
        if (data['createdAt'] != null) {
          final createdAt = (data['createdAt'] as Timestamp).toDate();
          final monthDiff =
              (now.year - createdAt.year) * 12 + now.month - createdAt.month;
          if (monthDiff >= 0 && monthDiff < 6) {
            final index = 5 - monthDiff;
            monthlyUserCounts[index]++;
          }
        }
      }

      // ---- Monthly Sales ----
      for (var order in ordersSnapshot.docs) {
        final data = order.data();
        if (data['createdAt'] != null) {
          final createdAt = (data['createdAt'] as Timestamp).toDate();
          final monthDiff =
              (now.year - createdAt.year) * 12 + now.month - createdAt.month;
          if (monthDiff >= 0 && monthDiff < 6) {
            final index = 5 - monthDiff;
            monthlySalesCounts[index]++;
          }
        }
      }

      setState(() {
        totalUsers = usersSnapshot.size;
        totalShops = shopsSnapshot.size;
        totalOrders = ordersSnapshot.size;
        totalAIAnalyses =
            aiSnapshot1.size + aiSnapshot2.size + aiSnapshot3.size;

        userGrowthData = [
          for (int i = 0; i < 6; i++)
            FlSpot(i.toDouble(), monthlyUserCounts[i].toDouble()),
        ];

        salesData = [
          for (int i = 0; i < 6; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: monthlySalesCounts[i].toDouble(),
                  color: Colors.deepPurple,
                  width: 18,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
        ];
      });
    } catch (e) {
      debugPrint("Error fetching dashboard data: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfff8f9fb),
      body: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: 1400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ---------- Title ----------
                Text(
                  "📊 Admin Dashboard",
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 24),

                // ---------- Stat Cards ----------
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    DashboardCard(
                      title: "Total Users",
                      value: totalUsers.toString(),
                      color: Colors.indigo,
                      icon: Icons.people_alt_rounded,
                    ),
                    DashboardCard(
                      title: "Active Shops",
                      value: totalShops.toString(),
                      color: Colors.deepPurple,
                      icon: Icons.store_mall_directory_rounded,
                    ),
                    DashboardCard(
                      title: "Total Orders",
                      value: totalOrders.toString(),
                      color: Colors.teal,
                      icon: Icons.shopping_bag_rounded,
                    ),
                    DashboardCard(
                      title: "AI Analyses",
                      value: totalAIAnalyses.toString(),
                      color: Colors.pinkAccent,
                      icon: Icons.auto_awesome_rounded,
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                // ---------- Charts ----------
                Wrap(
                  spacing: 24,
                  runSpacing: 24,
                  children: [
                    ChartCard(
                      title: "Monthly Shop Sales",
                      child: ShopSalesChart(data: salesData),
                    ),
                    ChartCard(
                      title: "AI Tool Insights",
                      child: AIToolInsightsSection(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =================== UI COMPONENTS =================== //

class DashboardCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Widget? extraWidget;

  const DashboardCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.extraWidget,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: 250,
      height: 160, // Slightly taller
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.9), color.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              child: Icon(icon, color: Colors.white, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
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
                  if (extraWidget != null) ...[
                    const SizedBox(height: 8),
                    extraWidget!,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChartCard extends StatelessWidget {
  final String title;
  final Widget child;

  const ChartCard({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 520,
      height: 300,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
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
          SizedBox(height: 220, child: child),
        ],
      ),
    );
  }
}

// =============== CHARTS =============== //

// class UserGrowthChart extends StatelessWidget {
//   final List<FlSpot> data;

//   const UserGrowthChart({super.key, required this.data});

//   @override
//   Widget build(BuildContext context) {
//     final now = DateTime.now();
//     final months = List.generate(6, (i) {
//       final date = DateTime(now.year, now.month - (5 - i));
//       const monthNames = [
//         "Jan",
//         "Feb",
//         "Mar",
//         "Apr",
//         "May",
//         "Jun",
//         "Jul",
//         "Aug",
//         "Sep",
//         "Oct",
//         "Nov",
//         "Dec",
//       ];
//       return monthNames[date.month - 1];
//     });

//     return LineChart(
//       LineChartData(
//         gridData: const FlGridData(show: false),
//         borderData: FlBorderData(show: false),
//         titlesData: FlTitlesData(
//           bottomTitles: AxisTitles(
//             sideTitles: SideTitles(
//               showTitles: true,
//               reservedSize: 30,
//               getTitlesWidget: (value, _) {
//                 final index = value.toInt();
//                 if (index >= 0 && index < months.length) {
//                   return Text(
//                     months[index],
//                     style: const TextStyle(fontSize: 12),
//                   );
//                 }
//                 return const SizedBox.shrink();
//               },
//             ),
//           ),
//           leftTitles: const AxisTitles(
//             sideTitles: SideTitles(showTitles: true, reservedSize: 40),
//           ),
//         ),
//         lineBarsData: [
//           LineChartBarData(
//             spots: data,
//             isCurved: true,
//             color: Colors.indigo,
//             barWidth: 3,
//             belowBarData: BarAreaData(
//               show: true,
//               color: Colors.indigo.withOpacity(0.15),
//             ),
//             dotData: const FlDotData(show: true),
//           ),
//         ],
//       ),
//     );
//   }
// }

class ShopSalesChart extends StatelessWidget {
  final List<BarChartGroupData> data;

  const ShopSalesChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return BarChart(
      BarChartData(
        borderData: FlBorderData(show: false),
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                const months = ["Apr", "May", "Jun", "Jul", "Aug", "Sep"];
                return Text(
                  months[value.toInt() % months.length],
                  style: const TextStyle(fontSize: 12),
                );
              },
            ),
          ),
        ),
        barGroups: data,
      ),
    );
  }
}

class AIToolInsightsSection extends StatefulWidget {
  const AIToolInsightsSection({super.key});

  @override
  State<AIToolInsightsSection> createState() => _AIToolInsightsSectionState();
}

class _AIToolInsightsSectionState extends State<AIToolInsightsSection> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        height: 400,
        width: 540,
        decoration: BoxDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [const SizedBox(height: 180, child: AIToolPieChart())],
        ),
      ),
    );
  }
}

/// Existing pie chart remains unchanged
class AIToolPieChart extends StatelessWidget {
  const AIToolPieChart({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('ai_analysis_results')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) return const Center(child: Text("No AI usage data"));

        final Map<String, int> toolUsage = {};
        for (var d in docs) {
          final data = d.data() as Map<String, dynamic>;
          final tool = data['toolUsed'] ?? 'Unknown';
          toolUsage[tool] = (toolUsage[tool] ?? 0) + 1;
        }

        return PieChart(
          PieChartData(
            centerSpaceRadius: 50,
            sectionsSpace: 3,
            sections: toolUsage.entries.map((e) {
              final color =
                  Colors.primaries[toolUsage.keys.toList().indexOf(e.key) %
                      Colors.primaries.length];
              return PieChartSectionData(
                value: e.value.toDouble(),
                title: e.key,
                color: color,
                radius: 70,
                titleStyle: GoogleFonts.poppins(
                  fontSize: 6,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

class AIToolUsageSummary extends StatelessWidget {
  const AIToolUsageSummary({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('ai_analysis_results')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Text(
            "Loading...",
            style: TextStyle(color: Colors.white70, fontSize: 12),
          );
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Text(
            "No data yet",
            style: TextStyle(color: Colors.white70, fontSize: 12),
          );
        }

        // Count usage per tool
        final Map<String, int> toolUsage = {};
        for (var d in docs) {
          final data = d.data() as Map<String, dynamic>;
          final tool = data['toolUsed'] ?? 'Unknown';
          toolUsage[tool] = (toolUsage[tool] ?? 0) + 1;
        }

        // Create a short readable summary
        final summary = toolUsage.entries
            .map((e) => "${e.key}: ${e.value}")
            .join("  |  ");

        return Text(
          summary,
          style: GoogleFonts.poppins(color: Colors.white, fontSize: 12),
        );
      },
    );
  }
}
