import 'package:flutter_test/flutter_test.dart';
import 'package:padmalaya_mobile/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Home screen renders core Padmalaya sections', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const PadmalayaApp());
    await tester.pump();

    expect(find.text('Padmalaya'), findsOneWidget);
    expect(find.text('Driving Training School'), findsOneWidget);
    expect(find.text('New Booking'), findsOneWidget);
    expect(find.text('See My Details'), findsOneWidget);
    expect(find.text('Slot Availability'), findsOneWidget);
    expect(find.text('Contact the school admin'), findsOneWidget);
  });
}
