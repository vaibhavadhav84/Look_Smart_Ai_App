import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:http/http.dart' as http;

/// Logs AI tool usage events to Firestore for analytics.
class AIUsageLogger {
  static Future<void> logFeatureUse({
    required String toolUsed,
    required bool success,
    required String feedback,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('ai_analysis_results').add({
        'toolUsed': toolUsed,
        'success': success,
        'feedback': feedback,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Failed to log AI feature usage: $e');
    }
  }
}

/// Service providing face-shape detection, style suggestions, and virtual try-on.
class AIService {
  final http.Client _httpClient = http.Client();

  String get _geminiApiKey {
    try {
      return dotenv.env['GEMINI_API_KEY']?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  String get _replicateToken {
    try {
      return dotenv.env['REPLICATE_API_TOKEN']?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  /// Detects the dominant face shape from a local image file path.
  Future<String> detectFaceShape(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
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
        throw Exception('No face detected. Please choose a clear frontal photo.');
      }

      final face = faces.first;
      final rect = face.boundingBox;
      final ratio = rect.width / (rect.height == 0 ? 1 : rect.height);

      String faceShape;
      if (ratio > 0.95) {
        faceShape = 'Square';
      } else if (ratio > 0.85) {
        faceShape = 'Round';
      } else {
        faceShape = 'Oval';
      }

      final leftCheek = face.landmarks[FaceLandmarkType.leftCheek];
      final rightCheek = face.landmarks[FaceLandmarkType.rightCheek];
      final leftMouth = face.landmarks[FaceLandmarkType.leftMouth];
      final rightMouth = face.landmarks[FaceLandmarkType.rightMouth];

      if (leftMouth != null &&
          rightMouth != null &&
          leftCheek != null &&
          rightCheek != null) {
        final jawWidth = (rightMouth.position.x - leftMouth.position.x).abs();
        final cheekWidth = (rightCheek.position.x - leftCheek.position.x).abs();
        if (cheekWidth > 0 && jawWidth < cheekWidth * 0.85) {
          faceShape = 'Heart / Diamond';
        }
      }

      return faceShape;
    } finally {
      await faceDetector.close();
    }
  }

  /// Generates personalized fashion, hairstyle, and color suggestions for a face shape.
  Future<String> generateStyleSuggestion(String faceShape) async {
    final apiKey = _geminiApiKey;
    if (apiKey.isNotEmpty) {
      try {
        final model = GenerativeModel(
          model: 'gemini-2.5-flash',
          apiKey: apiKey,
        );
        final response = await model.generateContent([
          Content.text(
            'Give concise, practical personal style, eyewear, neckline, and hairstyle suggestions for a $faceShape face shape in 4-5 short bullet points.',
          ),
        ]);
        final text = response.text?.trim();
        if (text != null && text.isNotEmpty) {
          return text;
        }
      } catch (e) {
        debugPrint('Gemini style suggestion fallback triggered: $e');
      }
    }

    return _fallbackFaceStyleSuggestion(faceShape);
  }

  /// Generates outfit and silhouette recommendations for a detected body shape.
  Future<String> generateBodyShapeSuggestion(String shape) async {
    final apiKey = _geminiApiKey;
    if (apiKey.isNotEmpty) {
      try {
        final model = GenerativeModel(
          model: 'gemini-2.5-flash',
          apiKey: apiKey,
        );
        final response = await model.generateContent([
          Content.text(
            'Give concise, practical outfit, fit, and styling recommendations for an $shape body shape in 4-5 short bullet points.',
          ),
        ]);
        final text = response.text?.trim();
        if (text != null && text.isNotEmpty) {
          return text;
        }
      } catch (e) {
        debugPrint('Gemini body shape suggestion fallback triggered: $e');
      }
    }

    return _fallbackBodyShapeSuggestion(shape);
  }

  /// Calls Replicate virtual try-on API when REPLICATE_API_TOKEN is configured.
  Future<String> tryOnLook({
    required String personImageUrl,
    required String hairstyleImageUrl,
  }) async {
    final token = _replicateToken;
    if (token.isEmpty) {
      throw Exception(
        'Virtual try-on is not configured. Add REPLICATE_API_TOKEN to .env.',
      );
    }

    final response = await _httpClient.post(
      Uri.parse('https://api.replicate.com/v1/predictions'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'input': {
          'person_image': personImageUrl,
          'hairstyle_image': hairstyleImageUrl,
        },
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Try-on request failed (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final output = data['output'];
    if (output is String && output.isNotEmpty) return output;
    if (output is List && output.isNotEmpty) return output.first.toString();
    throw Exception('Try-on response did not include an output image URL.');
  }

  String _fallbackFaceStyleSuggestion(String faceShape) {
    switch (faceShape) {
      case 'Square':
        return '• Soften strong jawline angles with curved or round eyewear frames.\n'
            '• Choose V-neck, scoop, and U-neck tops to elongate your proportions.\n'
            '• Layered waves or textured side-swept hairstyles add gentle movement.\n'
            '• Avoid boxy collars or sharp geometric earrings near the jaw.';
      case 'Round':
        return '• Angular, rectangular, or cat-eye glasses add crisp definition.\n'
            '• V-necks and vertical layering create a longer, balanced silhouette.\n'
            '• Volume at the crown and side parts complement facial proportions.\n'
            '• Avoid high crewnecks paired with chin-length blunt cuts.';
      case 'Heart / Diamond':
        return '• Rimless, oval, or light-frame aviators balance wider cheekbones.\n'
            '• Boat necks, off-shoulder, and A-line cuts harmonize upper and lower lines.\n'
            '• Side-swept bangs or chin-grazing layers soften the forehead.\n'
            '• Avoid heavy top-only volume that exaggerates forehead width.';
      case 'Oval':
      default:
        return '• Balanced proportions suit almost any eyewear from wayfarers to aviators.\n'
            '• Experiment freely with structured blazers, crewnecks, and V-necks.\n'
            '• Mid-length layers, sleek crops, or textured waves all frame naturally.\n'
            '• Focus on cohesive color palettes matching your skin undertone.';
    }
  }

  String _fallbackBodyShapeSuggestion(String shape) {
    switch (shape) {
      case 'Inverted Triangle':
        return '• Balance broader shoulders with wide-leg trousers, A-line skirts, or relaxed chinos.\n'
            '• Choose V-neck and scoop necklines over heavily padded shoulders.\n'
            '• Add subtle texture, pockets, or lighter tones on the lower half.\n'
            '• Keep jackets structured but minimal at the shoulder seam.';
      case 'Pear':
        return '• Highlight the upper body with structured blazers, boat necks, and brighter tops.\n'
            '• Opt for dark-wash straight or slightly flared trousers for clean balance.\n'
            '• Layer with tailored jackets ending at the high hip.\n'
            '• Use statement collars or scarves to draw focus upward.';
      case 'Hourglass':
        return '• Follow natural proportions with tailored, waist-defining silhouettes.\n'
            '• Wrap tops, belted coats, and fitted knitwear keep lines balanced.\n'
            '• High-rise trousers paired with tucked shirts highlight structure.\n'
            '• Avoid overly boxy layers that hide waist definition.';
      case 'Rectangle':
      default:
        return '• Create dimension with layered outerwear, textured fabrics, and structured blazers.\n'
            '• Belted silhouettes or contrasting top-and-bottom tones add shape.\n'
            '• Slim-tapered trousers and fitted crewnecks keep the frame sharp.\n'
            '• Mix matte and crisp fabrics for visual depth.';
    }
  }

  void dispose() {
    _httpClient.close();
  }
}
