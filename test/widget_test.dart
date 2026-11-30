import 'package:flutter_test/flutter_test.dart';
import 'package:mp3_player/main.dart';

void main() {
  testWidgets('player renders its branded header', (tester) async {
    await tester.pumpWidget(const LumaApp());
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Deli Kadir Müzik Dinliyor'), findsWidgets);
  });
}
