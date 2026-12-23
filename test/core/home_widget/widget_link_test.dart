import 'package:book_shelved/core/home_widget/home_widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every link reads back as its own route', () {
    for (final route in [
      WidgetLink.pile,
      WidgetLink.paywall,
      WidgetLink.book('dune'),
      WidgetLink.book('a/b ?#'),
    ]) {
      expect(WidgetLink.routeOf(Uri.parse(WidgetLink.to(route))), route);
    }
  });

  test('a link carries the mark iOS looks for', () {
    expect(
      Uri.parse(WidgetLink.to(WidgetLink.pile)).queryParameters,
      contains('homeWidget'),
    );
  });

  test('anything else opens nothing', () {
    for (final link in [
      '',
      'https://widget/book/dune',
      'gongbook://other/book/dune',
      'gongbook://widget/book/',
      'gongbook://widget/book/dune/more',
      'gongbook://widget/dev/gallery',
    ]) {
      expect(WidgetLink.routeOf(Uri.parse(link)), isNull, reason: link);
    }
  });
}
