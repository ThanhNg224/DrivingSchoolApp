import 'dart:async';

import 'package:driving_school_app/features/auth/domain/demo_auth_repository.dart';
import 'package:driving_school_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final class _PendingAuth implements DemoAuthRepository {
  final result = Completer<bool>();

  @override
  Future<bool> accepts(String username, String password) => result.future;
}

void main() {
  testWidgets('login requires a username and password', (tester) async {
    await tester.pumpWidget(const DrivingSchoolApp());

    final login = find.widgetWithText(FilledButton, 'Enter demo');
    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.pump();
    expect(find.text('Please enter username'), findsOneWidget);
    expect(find.text('Please enter password'), findsOneWidget);
  });

  testWidgets('disposing the login during submission is safe', (tester) async {
    final auth = _PendingAuth();
    await tester.pumpWidget(DrivingSchoolApp(auth: auth));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'demo');
    await tester.enterText(fields.at(1), 'placeholder');

    final login = find.widgetWithText(FilledButton, 'Enter demo');
    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    auth.result.complete(true);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
