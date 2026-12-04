import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class FAQPage extends StatefulWidget {
  const FAQPage({super.key});

  @override
  State<FAQPage> createState() => _FAQPageState();
}

class _FAQPageState extends State<FAQPage> {
  final List<Map<String, String>> faqs = [
    {
      'question': 'What is Advisor App?',
      'answer':
          'Advisor App is your personal AI-powered style and self-improvement advisor that helps you with fashion tips, color matching, and lifestyle guidance.',
    },
    {
      'question': 'How can I report an issue?',
      'answer':
          'Go to Settings → Report an Issue. Fill in the title and details, and submit. Our team will review and fix it as soon as possible.',
    },
    {
      'question': 'How do I suggest a new feature?',
      'answer':
          'In Settings, tap “Suggest new feature” and describe your idea. We review all suggestions regularly.',
    },
    {
      'question': 'How do I reset my password?',
      'answer':
          'On the login screen, tap “Forgot Password?” and follow the steps to receive a password reset email.',
    },
    {
      'question': 'Is my data safe?',
      'answer':
          'Yes, your data is securely stored and protected. We follow best practices for authentication and data security.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xff0F2027),
      appBar: AppBar(
        title: Text(
          'FAQs',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        backgroundColor: const Color(0xff2C5364),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: faqs.length,
        itemBuilder: (context, index) {
          final faq = faqs[index];
          return _buildFAQItem(faq['question']!, faq['answer']!);
        },
      ),
    );
  }

  Widget _buildFAQItem(String question, String answer) {
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      iconColor: Colors.white,
      collapsedIconColor: Colors.white70,
      title: Text(
        question,
        style: GoogleFonts.poppins(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            answer,
            style: GoogleFonts.poppins(
              color: Colors.white70,
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
