import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:examen_segundo_parcial/main.dart';

void main() {
  testWidgets('app renders home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Mis Videojuegos'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}