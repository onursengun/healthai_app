import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:healthai_app/main.dart';

void main() {
  testWidgets('HealthAI App initialization test', (WidgetTester tester) async {
    await tester.pumpWidget(const HealthAIApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}