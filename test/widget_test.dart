import 'package:flutter_test/flutter_test.dart';
import 'package:documentscanner/main.dart';

void main() {
  testWidgets('DocuScan app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const DocumentScannerApp());

    expect(find.text('DocuScan'), findsOneWidget);
  });
}