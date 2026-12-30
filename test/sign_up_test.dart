import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pathfolio/screens/auth/sign_up_screen.dart';

void main() {
  testWidgets('Sign up shows an error for a wrong email', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SignUpScreen()));
    const message = 'Enter a valid email, like name@mail.com';
    expect(find.text(message), findsNothing);

    // Boxes in order: name, email, password
    await tester.enterText(find.byType(TextFormField).at(1), 'abc');
    await tester.pump();
    expect(find.text(message), findsOneWidget);

    await tester.enterText(
        find.byType(TextFormField).at(1), 'name@mail.com');
    await tester.pump();
    expect(find.text(message), findsNothing);
  });
}
