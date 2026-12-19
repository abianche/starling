import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/main.dart';

void main() {
  testWidgets('the app shows the Starling game', (tester) async {
    await tester.pumpWidget(const MainApp());

    expect(find.byType(GameWidget<StarlingGame>), findsOneWidget);
  });
}
