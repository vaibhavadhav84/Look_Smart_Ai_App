import 'dart:io';
import 'package:advisor_app/Auth_Services/ai_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

class BodyShapeScreen extends StatefulWidget {
  final AIService aiService;
  const BodyShapeScreen({super.key, required this.aiService});

  @override
  State<BodyShapeScreen> createState() => _BodyShapeScreenState();
}

class _BodyShapeScreenState extends State<BodyShapeScreen> {
  final ImagePicker _picker = ImagePicker();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  File? _imageFile;
  String _result = 'Upload a full-body photo (front) for best results.';
  bool _isAnalyzing = false;

  late AIService _ai;

  @override
  void initState() {
    super.initState();
    _ai = widget.aiService;
  }

  Future<void> _pick(ImageSource src) async {
    final picked = await _picker.pickImage(source: src, imageQuality: 80);
    if (picked == null) return;

    final f = File(picked.path);
    setState(() {
      _imageFile = f;
      _result = 'Analyzing body shape...';
      _isAnalyzing = true;
    });

    await _analyzeBodyShape(f);
  }

  Future<void> _analyzeBodyShape(File image) async {
    setState(() => _isAnalyzing = true);

    final inputImage = InputImage.fromFile(image);
    final poseDetector = PoseDetector(
      options: PoseDetectorOptions(model: PoseDetectionModel.accurate),
    );

    try {
      final poses = await poseDetector.processImage(inputImage);

      if (poses.isEmpty) {
        setState(() {
          _result =
              '❌ Could not detect pose. Please upload a clear full-body photo.';
          _isAnalyzing = false;
        });
        return;
      }

      final pose = poses.first;
      final ls = pose.landmarks[PoseLandmarkType.leftShoulder];
      final rs = pose.landmarks[PoseLandmarkType.rightShoulder];
      final lh = pose.landmarks[PoseLandmarkType.leftHip];
      final rh = pose.landmarks[PoseLandmarkType.rightHip];

      if (ls == null || rs == null || lh == null || rh == null) {
        setState(() {
          _result = '⚠️ Pose landmarks incomplete. Try another clear image.';
          _isAnalyzing = false;
        });
        return;
      }

      final shoulderXSpan = (ls.x - rs.x).abs();
      final hipXSpan = (lh.x - rh.x).abs();
      final waistSpan = ((ls.x + lh.x) / 2 - (rs.x + rh.x) / 2).abs();

      final shoulderToHipRatio = shoulderXSpan / hipXSpan;
      String shape;

      if (shoulderToHipRatio > 1.15) {
        shape = 'Inverted Triangle';
      } else if (shoulderToHipRatio < 0.85) {
        shape = 'Pear';
      } else if (waistSpan < shoulderXSpan * 0.8 &&
          waistSpan < hipXSpan * 0.8) {
        shape = 'Hourglass';
      } else {
        shape = 'Rectangle';
      }

      final suggestions = await _ai.generateBodyShapeSuggestion(shape);

      final imageUrl = await _uploadImageToFirebase(image);

      await _firestore.collection('body_shape_analysis').add({
        'shape': shape,
        'suggestions': suggestions,
        'imageUrl': imageUrl,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      setState(() {
        _result = "$shape\n\n$suggestions";
        _isAnalyzing = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Result saved to Firestore ✅')),
      );
    } catch (e) {
      setState(() {
        _result = '❌ Analysis failed: $e';
        _isAnalyzing = false;
      });
    } finally {
      await poseDetector.close();
    }
  }

  Future<String> _uploadImageToFirebase(File image) async {
    final fileName =
        'body_analysis/${DateTime.now().millisecondsSinceEpoch}.jpg';
    final ref = _storage.ref().child(fileName);
    final uploadTask = ref.putFile(image);
    final snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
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
          'Body Shape Analysis',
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 100, 20, 20),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeInOut,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: Colors.white.withValues(alpha: 0.08),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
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
                            'Upload a full-body photo (front)',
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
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
