import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flip_tracker/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const FlipTrackerApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
