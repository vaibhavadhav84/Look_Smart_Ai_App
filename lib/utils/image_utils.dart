import 'package:palette_generator/palette_generator.dart';
import 'package:flutter/material.dart';

/// Small list of named colors; extend as needed.
final Map<String, Color> namedColors = {
  'Black': Colors.black,
  'White': Colors.white,
  'Red': Colors.red,
  'Pink': Colors.pink,
  'Orange': Colors.orange,
  'Yellow': Colors.yellow,
  'Green': Colors.green,
  'Blue': Colors.blue,
  'Indigo': Colors.indigo,
  'Purple': Colors.purple,
  'Brown': Colors.brown,
  'Grey': Colors.grey,
  'Teal': Colors.teal,
};

String nameForColor(Color c) {
  // Find nearest named color via Euclidean distance in RGB space
  double best = double.infinity;
  String bestName = 'Custom';

  for (final entry in namedColors.entries) {
    final nc = entry.value;

    final dr = (c.r * 255.0).round() - (nc.r * 255.0).round();
    final dg = (c.g * 255.0).round() - (nc.g * 255.0).round();
    final db = (c.b * 255.0).round() - (nc.b * 255.0).round();

    final dist = dr * dr + dg * dg + db * db;
    if (dist < best) {
      best = dist.toDouble();
      bestName = entry.key;
    }
  }
  return bestName;
}

Future<List<Color>> extractPaletteFromImageProvider(
  ImageProvider imageProvider, {
  int maximumColorCount = 6,
}) async {
  final palette = await PaletteGenerator.fromImageProvider(
    imageProvider,
    size: const Size(200, 200),
    maximumColorCount: maximumColorCount,
  );

  final colors = <Color>[];
  if (palette.dominantColor != null) {
    colors.add(palette.dominantColor!.color);
  }
  for (final sw in palette.colors) {
    if (!colors.contains(sw) && colors.length < maximumColorCount) {
      colors.add(sw);
    }
  }
  return colors;
}
