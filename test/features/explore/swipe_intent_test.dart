import 'package:book_shelved/core/data/explore/explore_swipe.dart';
import 'package:book_shelved/features/explore/swipe_intent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const width = 400.0;
  const past = width * 0.35;

  test('a drag means something from 35 % of the width', () {
    expect(SwipeIntent.at(const Offset(past, 0), width), SwipeDirection.want);
    expect(SwipeIntent.at(const Offset(-past, 0), width), SwipeDirection.skip);
    expect(SwipeIntent.at(const Offset(0, -past), width), SwipeDirection.have);
    expect(SwipeIntent.at(const Offset(past - 1, 0), width), isNull);
    expect(SwipeIntent.at(const Offset(0, past * 2), width), isNull);
    expect(SwipeIntent.at(Offset.zero, width), isNull);
  });

  test('a fling counts from a short drag the same way', () {
    SwipeDirection? release(Offset drag, Offset velocity) =>
        SwipeIntent.onRelease(drag, velocity, width);

    expect(
      release(const Offset(20, 0), const Offset(900, 0)),
      SwipeDirection.want,
    );
    expect(
      release(const Offset(0, -20), const Offset(0, -900)),
      SwipeDirection.have,
    );
    expect(release(const Offset(20, 0), const Offset(700, 0)), isNull);
    expect(release(const Offset(20, 0), const Offset(-900, 0)), isNull);
  });

  test('flinging a far card back keeps it', () {
    expect(
      SwipeIntent.onRelease(
        const Offset(past + 10, 0),
        const Offset(-900, 0),
        width,
      ),
      isNull,
    );
  });
}
