import 'package:book_shelved/app.dart';
import 'package:book_shelved/features/pile/pile_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepository;

void main() {
  testWidgets('App shows the pile at /', (tester) async {
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(find.byType(PilePage), findsOneWidget);
  });

  testWidgets('App provides the repositories it is given to every route', (
    tester,
  ) async {
    final repository = _FakeRepository();

    await tester.pumpWidget(
      App(
        repositories: [
          RepositoryProvider<_FakeRepository>.value(value: repository),
        ],
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.byType(PilePage));
    expect(context.read<_FakeRepository>(), same(repository));
  });
}
