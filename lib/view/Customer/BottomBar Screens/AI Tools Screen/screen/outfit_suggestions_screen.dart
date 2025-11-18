import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class OutfitSuggestionsScreen extends StatelessWidget {
  const OutfitSuggestionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xff0F2027),

      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Outfit Suggestions',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            _sectionTitle('Smart Casual — Day Out'),
            const SizedBox(height: 8),
            _glassCard(
              'Men: Slim chinos, plain tee, unstructured blazer, white sneakers.',
            ),
            _glassCard(
              'Women: High-waist jeans, blouse with slight puff sleeve, loafers, minimal jewelry.',
            ),
            const SizedBox(height: 12),
            _sectionTitle('Office — Business Casual'),
            const SizedBox(height: 8),
            _glassCard(
              'Tailored blazer, narrow trousers, button-down shirt, leather loafers or modest heels. Neutral palette to match your feature colors.',
            ),
            const SizedBox(height: 12),
            _sectionTitle('Evening — Date / Dinner'),
            const SizedBox(height: 8),
            _glassCard(
              'Wrap dress or fitted midi with heels, statement clutch; men: dark slim-fit shirt, tailored trousers, dress shoes.',
            ),
            const SizedBox(height: 12),
            _sectionTitle('Tips by Body Shape'),
            const SizedBox(height: 8),
            _glassCard(
              'Hourglass: Fitted silhouettes, wrap tops/dresses to highlight waist.',
            ),
            _glassCard('Pear: Bright tops and darker bottoms; A-line skirts.'),
            _glassCard(
              'Inverted Triangle: V-necks and tapered bottoms to balance shoulders.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t) {
    return Text(
      t,
      style: GoogleFonts.poppins(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: Colors.white70,
      ),
    );
  }

  Widget _glassCard(String t) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 4,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: Text(
        t,
        style: GoogleFonts.poppins(
          fontSize: 15,
          color: Colors.white70,
          height: 1.5,
        ),
      ),
    );
  }
}
