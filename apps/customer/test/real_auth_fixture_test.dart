import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../integration_test/real_auth_device_test.dart' as fixture;

void main() {
  testWidgets('native fixture refocuses an unfocused reused OTP field', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    const key = Key('fixtureOtp');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextFormField(key: key, controller: controller),
        ),
      ),
    );
    // Match IntegrationTestWidgetsFlutterBinding: no stub clearClient callback
    // resets focusedEditable when the production form unfocuses after submit.
    tester.testTextInput.unregister();
    addTearDown(tester.testTextInput.register);
    final field = find.byKey(key);
    await tester.enterText(field, '000000');
    await tester.pump();
    expect(controller.text == '000000', isTrue);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    // Reproduce the old native fixture behavior, without making a live request.
    await tester.enterText(field, '123456');
    await tester.pump();
    expect(
      controller.text == '000000',
      isTrue,
      reason: 'Legacy enterText must reproduce the dropped second input',
    );

    await fixture.enterRealAuthFixtureText(tester, key, '123456');
    expect(controller.text == '123456', isTrue);
    expect(tester.takeException(), isNull);
  });
}
