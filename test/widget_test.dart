import 'package:flutter_test/flutter_test.dart';
import 'package:spritelab_mobile/main.dart';

void main() {
  testWidgets('SpriteLabMobileApp renders without crashing', (tester) async {
    await tester.pumpWidget(const SpriteLabMobileApp());
    expect(find.byType(SpriteLabMobileApp), findsOneWidget);
  });
}
