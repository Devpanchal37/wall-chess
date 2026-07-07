import 'package:flutter_test/flutter_test.dart';
import 'package:wall_chess/main.dart';
import 'package:wall_chess/ui/board_viewport.dart';

void main() {
  testWidgets('app boots and shows the 3D board viewport', (tester) async {
    await tester.pumpWidget(const WallChessApp());
    expect(find.byType(BoardViewport), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
