import 'package:driving_school_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('login requires a username and password', (tester) async {
    await tester.pumpWidget(const DrivingSchoolApp());

    final login = find.widgetWithText(ElevatedButton, 'LOGIN');
    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Please enter username'), findsOneWidget);
    expect(find.text('Please enter password'), findsOneWidget);
  });

  testWidgets('disposing the login during submission is safe', (tester) async {
    await tester.pumpWidget(const DrivingSchoolApp());

    final login = find.widgetWithText(ElevatedButton, 'LOGIN');
    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
  });
}
