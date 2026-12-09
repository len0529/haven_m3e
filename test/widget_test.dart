import 'package:flutter_test/flutter_test.dart';
import 'package:haven_m3e/main.dart';

void main() {
  testWidgets('Haven app builds and shows the home tab', (WidgetTester tester) async {
    await tester.pumpWidget(const HavenApp());
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Home'), findsWidgets);
  });
}
