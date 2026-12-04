import 'dart:io';
import 'package:advisor_app/core/services/ai_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_fonts/google_fonts.dart';

class AiAnalysisScreen extends StatefulWidget {
  final AIService aiService; // Shared AIService instance

  const AiAnalysisScreen({super.key, required this.aiService});

  @override
  State<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends State<AiAnalysisScreen> {
  late final AIService _aiService;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  File? _selectedImage;
  String _faceShape = '';
  String _suggestions = '';
  String? _tryOnImageUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _aiService = widget.aiService;
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() {
        _selectedImage = File(picked.path);
        _faceShape = '';
        _suggestions = '';
        _tryOnImageUrl = null;
      });
    }
  }

  Future<void> _analyzeImage() async {
    if (_selectedImage == null) return;
    setState(() => _isLoading = true);

    try {
      final shape = await _aiService.detectFaceShape(_selectedImage!.path);
      final suggestions = await _aiService.generateStyleSuggestion(shape);

      // Save to Firestore
      await _firestore.collection('ai_analysis_results').add({
        'faceShape': shape,
        'suggestions': suggestions,
        'imagePath': _selectedImage!.path,
        'createdAt': FieldValue.serverTimestamp(),
      });

      setState(() {
        _faceShape = shape;
        _suggestions = suggestions;
      });
    } catch (e) {
      debugPrint("Error analyzing image: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to analyze image: $e")));
    }

    setState(() => _isLoading = false);
  }

  Future<void> _generateTryOn() async {
    setState(() => _isLoading = true);

    try {
      final result = await _aiService.tryOnLook(
        personImageUrl: "https://replicate.delivery/pbxt/person.jpg",
        hairstyleImageUrl:
            "https://replicate.delivery/pbxt/sample-hairstyle.png",
      );

      setState(() => _tryOnImageUrl = result);

      // Save try-on result
      await _firestore.collection('ai_analysis_results').add({
        'faceShape': _faceShape,
        'suggestions': _suggestions,
        'tryOnImageUrl': result,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error generating try-on: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to generate try-on: $e")));
    }

    setState(() => _isLoading = false);
  }

  @override
  void dispose() {
    _aiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'AI Style Advisor',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 20,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
      ),
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xff0F2027), Color(0xff203A43), Color(0xff2C5364)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 100, 20, 40),
          child: Column(
            children: [
              _buildImagePreview(),
              const SizedBox(height: 30),
              _buildButtons(),
              const SizedBox(height: 30),
              if (_isLoading)
                const CircularProgressIndicator(color: Colors.white)
              else if (_faceShape.isNotEmpty)
                _buildResultCard(),
              if (_tryOnImageUrl != null)
                Padding(
                  padding: const EdgeInsets.only(top: 25),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.network(
                      _tryOnImageUrl!,
                      height: 250,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: Colors.white.withValues(alpha: 0.1),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: _selectedImage != null
            ? Image.file(
                _selectedImage!,
                height: 230,
                width: double.infinity,
                fit: BoxFit.cover,
              )
            : Container(
                height: 230,
                alignment: Alignment.center,
                child: Text(
                  "No image selected",
                  style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildActionButton(
          icon: Icons.image,
          label: "Pick Image",
          color: Colors.purpleAccent,
          onPressed: _pickImage,
        ),
        const SizedBox(width: 15),
        _buildActionButton(
          icon: Icons.analytics_outlined,
          label: "Analyze",
          color: Colors.deepPurple,
          onPressed: _isLoading ? null : _analyzeImage,
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, color: Colors.white),
      label: Text(
        label,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: onPressed == null ? 0.5 : 1),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildResultCard() {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: Colors.white.withValues(alpha: 0.08),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Detected Face Shape",
            style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 6),
          Text(
            _faceShape,
            style: GoogleFonts.poppins(
              color: Colors.pinkAccent,
              fontSize: 22,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _suggestions,
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 16,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: ElevatedButton.icon(
              onPressed: _generateTryOn,
              icon: const Icon(Icons.face_retouching_natural),
              label: const Text("Try Virtual Look"),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
