import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:advisor_app/features/customer/home_page_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DesiredStyleScreen extends StatefulWidget {
  const DesiredStyleScreen({super.key});

  @override
  State<DesiredStyleScreen> createState() => _DesiredStyleScreenState();
}

class _DesiredStyleScreenState extends State<DesiredStyleScreen> {
  final TextEditingController _controller = TextEditingController();
  String? selectedChip;
  final List<String> ideas = ["Minimalist", "Quiet Luxury", "Casual Chic"];

  bool get canContinue =>
      _controller.text.trim().isNotEmpty || selectedChip != null;

  Future<void> _saveDesiredStyle() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'desiredStyle': _controller.text.trim(),
      }, SetOptions(merge: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        title: Text(
          "About You",
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Text(
                "EN",
                style: GoogleFonts.poppins(
                  color: Colors.black,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            LinearProgressIndicator(
              value: 0.85,
              color: Colors.green.shade800,
              backgroundColor: Colors.grey.shade300,
              minHeight: 6,
            ),
            const SizedBox(height: 30),
            Text(
              "What's your desired style?",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Share your style aspirations, absolute no-gos, and personal preferences.",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _controller,
              maxLines: 5,
              onChanged: (_) {
                setState(() {
                  if (_controller.text != selectedChip) selectedChip = null;
                });
              },
              decoration: InputDecoration(
                hintText:
                    "E.g. I love minimalist Scandinavian style…\nNo skinny jeans or animal prints...",
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(
                    color: Colors.green.shade800,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Some ideas to get you started:",
              style: GoogleFonts.poppins(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              children: ideas.map((idea) {
                final isSelected = idea == selectedChip;
                return ChoiceChip(
                  label: Text(idea),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        selectedChip = idea;
                        _controller.text = idea;
                      } else {
                        selectedChip = null;
                        _controller.clear();
                      }
                    });
                  },
                  backgroundColor: Colors.white,
                  selectedColor: Colors.green.shade800,
                  labelStyle: GoogleFonts.poppins(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: FontWeight.w500,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                    side: BorderSide(
                      color: isSelected
                          ? Colors.green.shade800
                          : Colors.grey.shade400,
                    ),
                  ),
                  elevation: 3,
                  shadowColor: Colors.black26,
                );
              }).toList(),
            ),
            const Spacer(),
            GestureDetector(
              onTap: canContinue
                  ? () async {
                      await _saveDesiredStyle();
                      if (!context.mounted) return;

                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (context) => const HomePageScreen(),
                        ),
                      );
                    }
                  : null,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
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
                            blurRadius: 10,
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
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
