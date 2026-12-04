import 'package:flutter/material.dart';

class GroomingTipsScreen extends StatelessWidget {
  const GroomingTipsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Grooming Tips',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            children: [
              _tipCard(
                title: 'Skin Basics',
                body:
                    'Cleanse twice daily, moisturize, and apply sunscreen every morning.',
                color: Colors.pinkAccent,
              ),
              _tipCard(
                title: 'Hair Health',
                body:
                    'Use a gentle shampoo, condition regularly, reduce heat styling, and get trims every 6–8 weeks.',
                color: Colors.blueAccent,
              ),
              _tipCard(
                title: 'Personal Style',
                body:
                    'Invest in 2–3 well-fitting basics and layer with statement pieces. Fit matters more than price.',
                color: Colors.greenAccent,
              ),
              _tipCard(
                title: 'Confidence',
                body:
                    'Stand tall, practice eye contact, and wear what makes you feel good — confidence is your best accessory.',
                color: Colors.orangeAccent,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipCard({
    required String title,
    required String body,
    required Color color,
  }) {
    return Card(
      color: const Color(0xff1C1C1E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.spa, color: color, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: const TextStyle(fontSize: 15, color: Colors.white70),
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
