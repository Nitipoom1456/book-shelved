import 'dart:typed_data';

abstract interface class HomeWidgets {
  Future<void> show(Map<String, Object?> card, {Uint8List? picture});

  Stream<String> get taps;

  Future<String?> takeLaunchRoute();
}

abstract final class WidgetLink {
  static const pile = '/';
  static const paywall = '/paywall';

  static String book(String id) => '/book/${Uri.encodeComponent(id)}';

  static const _scheme = 'gongbook';
  static const _host = 'widget';

  static String to(String route) => '$_scheme://$_host$route?homeWidget';

  static String? routeOf(Uri uri) {
    if (uri.scheme != _scheme || uri.host != _host) return null;
    return switch (uri.pathSegments) {
      [] || [''] => pile,
      ['paywall'] => paywall,
      ['book', final id] when id.isNotEmpty => book(id),
      _ => null,
    };
  }
}
