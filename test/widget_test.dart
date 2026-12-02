
import 'package:flutter_test/flutter_test.dart';
import 'package:number_guessing_game/main.dart';

void main() {
  testWidgets('Number Adventure app opens successfully',
      (WidgetTester tester) async {
    await tester.pumpWidget(const NumberGuessingGame());

    expect(find.text('🌟 NUMBER ADVENTURE 🌟'), findsOneWidget);
    expect(find.text('Find the secret number!'), findsOneWidget);
    expect(find.text('▶ PLAY!'), findsOneWidget);
  });
}
