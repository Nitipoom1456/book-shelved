import 'package:flutter/painting.dart';

abstract interface class CoverCache {
  ImageProvider imageOf(String url);

  bool isKept(String url);

  Future<void> keepOnly(Set<String> urls);
}
