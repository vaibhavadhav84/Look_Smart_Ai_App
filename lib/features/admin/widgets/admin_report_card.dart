import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminReportCard extends StatelessWidget {
  final String title;
  final String description;
  final String email;
  final DateTime? date;
  final IconData icon;
  final Color color;

  const AdminReportCard({
    super.key,
    required this.title,
    required this.description,
    required this.email,
    required this.icon,
    required this.color,
    this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white.withValues(alpha: 0.1),
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.2),
          child: Icon(icon, color: color),
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          description,
          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              email,
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
            if (date != null)
              Text(
                "${date!.day}/${date!.month}/${date!.year}",
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }
}
