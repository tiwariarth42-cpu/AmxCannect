import 'package:flutter_test/flutter_test.dart';

import 'package:AmxConnect_ui/main.dart';

void main() {
  testWidgets('Login screen renders key elements', (WidgetTester tester) async {
    await tester.pumpWidget(const AmxConnectApp());

    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Welcome Back !'), findsOneWidget);
    expect(find.text('AmxConnect'), findsOneWidget);
    expect(find.text('Log in'), findsOneWidget);
    expect(find.text('Create'), findsOneWidget);
  });
}
