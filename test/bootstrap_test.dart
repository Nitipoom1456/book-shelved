import 'package:book_shelved/app.dart';
import 'package:book_shelved/bootstrap.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('bootstrap runs the App', (tester) async {
    await bootstrap();
    await tester.pumpAndSettle();

    expect(find.byType(App), findsOneWidget);
  });
}
