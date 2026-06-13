import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flunexia_app/main.dart';

void main() {
  testWidgets('App bootstrap shows loading indicator', (WidgetTester tester) async {
    await tester.pumpWidget(const FlunexiaApp());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
