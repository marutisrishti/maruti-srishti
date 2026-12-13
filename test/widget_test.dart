import 'package:flutter_test/flutter_test.dart';
import 'package:maruti_srishti/main.dart';

void main() {
  testWidgets('welcome screen displays app name', (tester) async {
    await tester.pumpWidget(const MarutiSrishtiApp());
    expect(find.text('MARUTI SRISHTI'), findsOneWidget);
    expect(find.text('Continue as Admin'), findsOneWidget);
  });
}
