// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:advisor_app/Auth_Services/ai_service.dart';
import 'package:advisor_app/view/Customer/BottomBar%20Screens/AI%20Tools%20Screen/screen/grooming_tips_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('GroomingTipsScreen renders style guidance cards', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: GroomingTipsScreen()));

    expect(find.text('Grooming Tips'), findsOneWidget);
    expect(find.text('Skin Basics'), findsOneWidget);
    expect(find.text('Hair Health'), findsOneWidget);
    expect(find.text('Personal Style'), findsOneWidget);
    expect(find.text('Confidence'), findsOneWidget);
  });

  test('AIService returns fallback suggestions when API key is empty', () async {
    final aiService = AIService();
    final faceSuggestion = await aiService.generateStyleSuggestion('Oval');
    final bodySuggestion = await aiService.generateBodyShapeSuggestion(
      'Hourglass',
    );

    expect(faceSuggestion, isNotEmpty);
    expect(bodySuggestion, isNotEmpty);
    aiService.dispose();
  });
}
