import 'package:flutter_test/flutter_test.dart';
import 'package:iperf3/main.dart';

void main() {
  testWidgets('App 能正常启动', (WidgetTester tester) async {
    await tester.pumpWidget(const Iperf3App());
    expect(find.text('iperf3 测速'), findsOneWidget);
  });
}
