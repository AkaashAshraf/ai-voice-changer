// Replaces the default counter-app template `flutter create` generates
// (which referenced a `MyApp` class and counter UI that don't exist in
// this app). This is a basic smoke test: it just confirms the app boots
// to the user list screen without throwing.

import 'package:ai_voice_generator/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App boots to the user list screen without crashing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: AiVoiceGeneratorApp()),
    );

    // One extra pump lets pending provider work (e.g. the initial user
    // list load, which will fail fast with MissingPluginException under
    // `flutter test` since there's no real device/plugins) settle into
    // whatever state it resolves to — loading, error, or data all render
    // fine, so this deliberately doesn't assert on that.
    await tester.pump();

    expect(find.text('Voice Studio'), findsOneWidget);
  });
}
