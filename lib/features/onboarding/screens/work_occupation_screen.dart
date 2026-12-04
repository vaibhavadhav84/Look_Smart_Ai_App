import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:advisor_app/features/onboarding/screens/desired_style_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class WorkOccupationScreen extends StatefulWidget {
  const WorkOccupationScreen({super.key});

  @override
  State<WorkOccupationScreen> createState() => _WorkOccupationScreenState();
}

class _WorkOccupationScreenState extends State<WorkOccupationScreen> {
  final TextEditingController _controller = TextEditingController();
  String? selectedOccupation;

  final List<String> occupations = [
    "Student",
    "Marketing Lead",
    "Software Engineer",
    "Teacher",
    "Sales Manager",
    "Accountant",
    "Designer",
    "Business Owner",
    "Lawyer",
  ];

  Future<void> _saveToFirestore(String occupation) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
      'occupation': occupation,
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    final bool canContinue =
        (selectedOccupation != null && selectedOccupation!.isNotEmpty) ||
        _controller.text.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "About You",
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            LinearProgressIndicator(
              value: 0.75,
              color: Colors.green.shade800,
              backgroundColor: Colors.grey.shade300,
              minHeight: 6,
            ),
            const SizedBox(height: 30),
            Text(
              "What do you do for work?",
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            TextField(
              controller: _controller,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: "Type occupation here",
                filled: true,
                fillColor: Colors.white,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                // boxShadow: [
                //   BoxShadow(
                //     color: Colors.black12,
                //     blurRadius: 4,
                //     offset: Offset(0, 2),
                // ),
                // ],
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: occupations.map((occupation) {
                final isSelected = selectedOccupation == occupation;
                return ChoiceChip(
                  label: Text(
                    occupation,
                    style: GoogleFonts.poppins(
                      color: isSelected ? Colors.white : Colors.black,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: Colors.green.shade800,
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected
                          ? Colors.green.shade800
                          : Colors.grey.shade300,
                    ),
                  ),
                  onSelected: (selected) {
                    setState(() {
                      selectedOccupation = selected ? occupation : null;
                      _controller.clear();
                    });
                  },
                );
              }).toList(),
            ),
            const Spacer(),
            GestureDetector(
              onTap: canContinue
                  ? () async {
                      final selected =
                          selectedOccupation ?? _controller.text.trim();
                      await _saveToFirestore(selected);
                      if (!context.mounted) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const DesiredStyleScreen(),
                        ),
                      );
                    }
                  : null,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: canContinue
                      ? const LinearGradient(
                          colors: [Color(0xFFB987FF), Color(0xFFFF9FBF)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                      : null,
                  color: canContinue ? null : Colors.grey.shade400,
                  boxShadow: canContinue
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : [],
                ),
                child: Center(
                  child: Text(
                    "Continue",
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
