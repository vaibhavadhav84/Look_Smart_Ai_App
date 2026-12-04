import 'package:advisor_app/core/services/ai_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:advisor_app/features/customer/ai_tools/screens/ai_analysis_screen.dart';
import 'package:advisor_app/features/customer/ai_tools/screens/body_shape_screen.dart';
import 'package:advisor_app/features/customer/ai_tools/screens/hairstyle_screen.dart';
import 'package:advisor_app/features/customer/ai_tools/screens/outfit_suggestions_screen.dart';
import 'package:advisor_app/features/customer/ai_tools/screens/grooming_tips_screen.dart';

class AiToolScreen extends StatelessWidget {
  const AiToolScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xff0F2027),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                // App title
                Text(
                  'LookSmart',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your AI-Powered Style Assistant',
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 35),

                // AI feature cards
                _buildFeatureCard(
                  context,
                  icon: Icons.palette_rounded,
                  title: 'AI Analysis',
                  description: 'Discover your perfect color palette.',
                  color: Colors.pinkAccent,
                  onTap: () async {
                    await AIUsageLogger.logFeatureUse(
                      toolUsed: "AI Analysis",
                      success: true,
                      feedback: "User opened AI Analysis feature",
                    );
                    if (!context.mounted) return;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            AiAnalysisScreen(aiService: AIService()),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 18),

                _buildFeatureCard(
                  context,
                  icon: Icons.accessibility_new_rounded,

                  title: 'Body Shape Analysis',
                  description: 'Understand your unique body type.',
                  color: Colors.pinkAccent,
                  onTap: () async {
                    await AIUsageLogger.logFeatureUse(
                      toolUsed: "Body Shape Analysis",
                      success: true,
                      feedback: "User opened Body Shape Analysis feature",
                    );
                    if (!context.mounted) return;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            BodyShapeScreen(aiService: AIService()),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 18),

                _buildFeatureCard(
                  context,
                  icon: Icons.face_retouching_natural_rounded,

                  title: 'Hairstyle Recommendations',
                  description: 'Find the styles that suit you best.',
                  color: Colors.pinkAccent,
                  onTap: () async {
                    await AIUsageLogger.logFeatureUse(
                      toolUsed: "Hairstyle Recommendations",
                      success: true,
                      feedback: "User opened Hairstyle Recommendations feature",
                    );
                    if (!context.mounted) return;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            HairstyleScreen(aiService: AIService()),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),

                _buildFeatureCard(
                  context,
                  icon: Icons.checkroom_rounded,

                  title: 'Outfit Suggestions',
                  description: 'Get personalized fashion insights',
                  color: Colors.pinkAccent,
                  onTap: () async {
                    await AIUsageLogger.logFeatureUse(
                      toolUsed: "Outfit Suggestions",
                      success: true,
                      feedback: "User opened Outfit Suggestions feature",
                    );
                    if (!context.mounted) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => OutfitSuggestionsScreen(),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 18),

                _buildFeatureCard(
                  context,
                  icon: Icons.spa_rounded,
                  title: 'Grooming Tips',
                  description: 'Style and self-improvement guidance.',
                  color: Colors.pinkAccent,
                  onTap: () async {
                    await AIUsageLogger.logFeatureUse(
                      toolUsed: "Grooming Tips",
                      success: true,
                      feedback: "User opened Grooming Tips feature",
                    );
                    if (!context.mounted) return;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => GroomingTipsScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.9),
                    color.withValues(alpha: 0.6),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: Colors.white70,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white54,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
