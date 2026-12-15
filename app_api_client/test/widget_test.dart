import 'package:flutter_test/flutter_test.dart';
import 'package:soil_water_app/main.dart';

void main() {
  testWidgets('app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const SoilSmartApp());
    await tester.pump();
    expect(find.byType(SoilSmartApp), findsOneWidget);
  });
}
