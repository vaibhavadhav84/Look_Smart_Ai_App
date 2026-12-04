import 'dart:developer';

class TryOnResult {
  final String generatedImageUrl;
  final String status;
  final String? message;
  final List<String>? outputImages;
  final List<String>? proxyImages;
  final List<String>? futureLinks;
  final String? fetchResult;
  final String? generationId;
  final double? processingTime;
  final int? eta;

  TryOnResult({
    required this.generatedImageUrl,
    required this.status,
    this.message,
    this.outputImages,
    this.proxyImages,
    this.futureLinks,
    this.fetchResult,
    this.generationId,
    this.processingTime,
    this.eta,
  });

  // FIXED: Improved parsing logic to handle different response formats
  factory TryOnResult.fromMap(Map<String, dynamic> map) {
    String imageUrl = '';
    List<String>? outputUrls;
    List<String>? proxyUrls;
    List<String>? futureUrls;

    // Priority 1: Check for output array (main result)
    if (map['output'] != null &&
        map['output'] is List &&
        (map['output'] as List).isNotEmpty) {
      outputUrls = List<String>.from(map['output']);
      imageUrl = outputUrls.first;
      log('[log] Found output URL: $imageUrl'); // DEBUG
    }

    // Priority 2: Check for proxy_links array
    if (map['proxy_links'] != null && map['proxy_links'] is List) {
      proxyUrls = List<String>.from(map['proxy_links']);
      // Use proxy link if no output found
      if (imageUrl.isEmpty && proxyUrls.isNotEmpty) {
        imageUrl = proxyUrls.first;
        log('[log] Using proxy URL: $imageUrl'); // DEBUG
      }
    }

    // Priority 3: Check for future_links array
    if (map['future_links'] != null && map['future_links'] is List) {
      futureUrls = List<String>.from(map['future_links']);
      // Use future link if no other images found
      if (imageUrl.isEmpty && futureUrls.isNotEmpty) {
        imageUrl = futureUrls.first;
        log('[log] Using future URL: $imageUrl'); // DEBUG
      }
    }

    // Priority 4: Fallback checks for other possible response formats
    if (imageUrl.isEmpty) {
      if (map['generated_image_url'] != null) {
        imageUrl = map['generated_image_url'];
      } else if (map['image'] != null) {
        imageUrl = map['image'];
      } else if (map['result'] != null) {
        imageUrl = map['result'];
      }
    }

    log('[log] Final parsed image URL: $imageUrl'); // DEBUG

    return TryOnResult(
      generatedImageUrl: imageUrl,
      status: map['status'] ?? 'unknown',
      message: map['message'] ?? map['tip'],
      outputImages: outputUrls,
      proxyImages: proxyUrls,
      futureLinks: futureUrls,
      fetchResult: map['fetch_result'],
      generationId: map['id']?.toString(),
      processingTime: map['processing_time']?.toDouble(),
      eta: map['eta']?.toInt(),
    );
  }

  // FIXED: More robust validation
  bool get isSuccess => status == 'success';
  bool get isProcessing => status == 'processing';
  bool get hasValidImage {
    final isValid =
        generatedImageUrl.isNotEmpty &&
        (generatedImageUrl.startsWith('http://') ||
            generatedImageUrl.startsWith('https://'));
    log(
      '[log] hasValidImage check: $isValid for URL: $generatedImageUrl',
    ); // DEBUG
    return isValid;
  }
}
