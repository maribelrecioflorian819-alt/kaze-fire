import 'package:flutter_test/flutter_test.dart';
import 'package:kaze_fire/main.dart';

void main() {
  testWidgets('Wandel Inc splash screen renders', (WidgetTester tester) async {
    await tester.pumpWidget(const KazeFireApp());
    expect(find.text('WANDEL INC'), findsOneWidget);
  });
}
