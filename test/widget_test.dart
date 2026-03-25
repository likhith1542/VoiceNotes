import 'package:flutter_test/flutter_test.dart';
import 'package:voicenotes/main.dart';

void main() {
  testWidgets('App launches without crash', (WidgetTester tester) async {
    await tester.pumpWidget(const VoiceNotesApp());
    // Just verify it renders without throwing
    expect(find.byType(VoiceNotesApp), findsOneWidget);
  });
}
