import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:smart_medbox/main.dart';
import 'package:smart_medbox/providers/medbox_provider.dart';

void main() {
  testWidgets('Smart MedBox renders Login screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MedBoxProvider(),
        child: const SmartMedBoxApp(),
      ),
    );

    expect(find.text('Smart MedBox'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}