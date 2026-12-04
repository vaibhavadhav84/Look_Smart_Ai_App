import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:advisor_app/features/onboarding/screens/work_occupation_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BrandsScreen extends StatefulWidget {
  const BrandsScreen({super.key});

  @override
  State<BrandsScreen> createState() => _BrandsScreenState();
}

class _BrandsScreenState extends State<BrandsScreen> {
  final List<String> allBrands = [
    "A.P.C",
    "Abercrombie",
    "Acne Studios",
    "Adidas",
    "Aime Leon Dore",
    "American Eagle",
    "Balenciaga",
    "Bershka",
    "Calvin Klein",
    "Gucci",
    "H&M",
    "Levi’s",
    "Nike",
    "Prada",
    "Reebok",
    "Supreme",
    "Tom Ford",
    "Uniqlo",
    "Walmart",
    "Zara",
  ];

  List<String> selectedBrands = [];
  String searchQuery = "";

  Future<void> _saveBrands() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'brands': selectedBrands,
      }, SetOptions(merge: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredBrands = allBrands
        .where((b) => b.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();

    final canContinue = selectedBrands.length >= 3;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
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
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            LinearProgressIndicator(
              value: 0.5,
              backgroundColor: Colors.grey.shade300,
              color: Colors.green.shade800,
              minHeight: 6,
            ),
            const SizedBox(height: 30),
            Center(
              child: Column(
                children: [
                  Text(
                    "Choose 3 or more brands",
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "They can be brands of clothes you currently own or want",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Selected: ${selectedBrands.length}/3",
                    style: GoogleFonts.poppins(
                      color: canContinue ? Colors.green.shade800 : Colors.red,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              decoration: InputDecoration(
                hintText: "Find brands",
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: 16,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value;
                });
              },
            ),
            const SizedBox(height: 20),
            Expanded(
              child: filteredBrands.isEmpty
                  ? Center(
                      child: Text(
                        "No brands found",
                        style: GoogleFonts.poppins(color: Colors.grey),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filteredBrands.length,
                      separatorBuilder: (_, _) =>
                          Divider(color: Colors.grey.shade300, height: 1),
                      itemBuilder: (context, index) {
                        final brand = filteredBrands[index];
                        final isSelected = selectedBrands.contains(brand);

                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          tileColor: isSelected
                              ? Colors.green.shade50
                              : Colors.white,
                          title: Text(
                            brand,
                            style: GoogleFonts.poppins(
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          trailing: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Colors.green.shade800
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.green.shade800,
                                width: 2,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: Colors.black26,
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Icon(
                              isSelected ? Icons.check : Icons.add,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.green.shade800,
                              size: 18,
                            ),
                          ),
                          onTap: () {
                            setState(() {
                              if (isSelected) {
                                selectedBrands.remove(brand);
                              } else if (selectedBrands.length < 10) {
                                selectedBrands.add(brand);
                              }
                            });
                          },
                        );
                      },
                    ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: canContinue
                  ? () async {
                      await _saveBrands();
                      if (!context.mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const WorkOccupationScreen(),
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
