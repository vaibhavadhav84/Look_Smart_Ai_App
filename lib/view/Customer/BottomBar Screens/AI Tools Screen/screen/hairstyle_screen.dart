import 'dart:io';
import 'package:advisor_app/Auth_Services/ai_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class HairstyleScreen extends StatefulWidget {
  const HairstyleScreen({super.key, required AIService aiService});

  @override
  State<HairstyleScreen> createState() => _HairstyleScreenState();
}

class _HairstyleScreenState extends State<HairstyleScreen> {
  File? _imageFile;
  String _result =
      'Upload a headshot (clear frontal face) to get hairstyle suggestions.';
  final ImagePicker _picker = ImagePicker();
  bool _isAnalyzing = false;

  Future<void> _pick(ImageSource src) async {
    final picked = await _picker.pickImage(source: src, imageQuality: 85);
    if (picked == null) return;
    final f = File(picked.path);
    setState(() {
      _imageFile = f;
      _result = 'Analyzing face...';
      _isAnalyzing = true;
    });
    await _analyzeFace(f);
  }

  Future<void> _analyzeFace(File f) async {
    setState(() => _isAnalyzing = true);

    final inputImage = InputImage.fromFile(f);
    final faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableContours: true,
        enableLandmarks: true,
        minFaceSize: 0.15,
      ),
    );

    try {
      final faces = await faceDetector.processImage(inputImage);

      if (faces.isEmpty) {
        if (!mounted) return;
        setState(() {
          _result = 'No face detected. Please use a clear frontal photo.';
          _isAnalyzing = false;
        });
        return;
      }

      final face = faces.first;
      final leftCheek = face.landmarks[FaceLandmarkType.leftCheek];
      final rightCheek = face.landmarks[FaceLandmarkType.rightCheek];
      final leftMouth = face.landmarks[FaceLandmarkType.leftMouth];
      final rightMouth = face.landmarks[FaceLandmarkType.rightMouth];

      final rect = face.boundingBox;
      final width = rect.width;
      final height = rect.height;
      final ratio = width / height;

      String faceShape;
      if (ratio > 0.95) {
        faceShape = 'Square';
      } else if (ratio > 0.85) {
        faceShape = 'Round';
      } else {
        faceShape = 'Oval';
      }

      if (leftMouth != null &&
          rightMouth != null &&
          leftCheek != null &&
          rightCheek != null) {
        final jawWidth = (rightMouth.position.x - leftMouth.position.x).abs();
        final cheekWidth = (rightCheek.position.x - leftCheek.position.x).abs();
        if (jawWidth < cheekWidth * 0.85) {
          faceShape = 'Heart / Diamond';
        }
      }

      final suggestions = _hairstylesForFaceShape(faceShape);

      // ✅ Save results to Firestore
      await FirebaseFirestore.instance.collection('hairstyle_results').add({
        'faceShape': faceShape,
        'suggestions': suggestions,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() {
        _result = '$faceShape face\n\n$suggestions';
        _isAnalyzing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _result = 'Face analysis error: $e';
        _isAnalyzing = false;
      });
    } finally {
      await faceDetector.close();
    }
  }

  String _hairstylesForFaceShape(String shape) {
    switch (shape) {
      case 'Square':
        return 'Layered waves, side-swept bangs, or long layers. Avoid blunt cuts that emphasize the jawline.';
      case 'Round':
        return 'Long layered cuts, voluminous top, and side parting. Avoid chin-length bobs with no layers.';
      case 'Oval':
        return 'Most styles suit you: blunt bobs, long waves, pixie cuts, or layered mid-lengths.';
      case 'Heart / Diamond':
        return 'Side-swept bangs or chin-length bobs. Avoid too much volume on top.';
      default:
        return 'Soft layers and side parts to frame the face.';
    }
  }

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
          'Hairstyle Recommendations',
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
        padding: const EdgeInsets.fromLTRB(20, 100, 20, 20),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeInOut,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                color: Colors.white.withValues(alpha: 0.08),
                border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _imageFile != null
                    ? Image.file(
                        _imageFile!,
                        height: 280,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      )
                    : Container(
                        height: 280,
                        alignment: Alignment.center,
                        child: Text(
                          'Upload a clear headshot (frontal)',
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionButton(
                  Icons.camera_alt_rounded,
                  'Camera',
                  Colors.deepPurple,
                  () => _pick(ImageSource.camera),
                ),
                const SizedBox(width: 14),
                _buildActionButton(
                  Icons.photo_library_rounded,
                  'Gallery',
                  Colors.pinkAccent,
                  () => _pick(ImageSource.gallery),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                  ),
                ),
                child: _isAnalyzing
                    ? const Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      )
                    : SingleChildScrollView(
                        child: Text(
                          _result,
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            height: 1.5,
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

  Widget _buildActionButton(
    IconData icon,
    String label,
    Color color,
    VoidCallback onTap,
  ) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: Colors.white),
      label: Text(
        label,
        style: GoogleFonts.poppins(
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 4,
      ),
    );
  }
}
