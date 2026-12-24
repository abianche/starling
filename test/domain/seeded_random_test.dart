import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/seeded_random.dart';

void main() {
  test('gives the published SplitMix64 sequence', () {
    final random = SeededRandom(1234567);
    expect(
      [
        for (var i = 0; i < 3; i++)
          BigInt.from(random.nextBits()).toUnsigned(64),
      ],
      [
        BigInt.parse('6457827717110365317'),
        BigInt.parse('3203168211198807973'),
        BigInt.parse('9817491932198370423'),
      ],
    );
  });

  test('streams of one seed are different sequences', () {
    final firsts = {
      for (var stream = 0; stream < 100; stream++)
        SeededRandom(7, stream: stream).nextBits(),
    };
    expect(firsts, hasLength(100));
  });

  test('nextInt covers its range evenly and never leaves it', () {
    final random = SeededRandom(42);
    final counts = List.filled(6, 0);
    for (var i = 0; i < 60000; i++) {
      counts[random.nextInt(6)]++;
    }
    expect(counts, everyElement(inInclusiveRange(9500, 10500)));
  });

  test('rejects a seed or stream out of range', () {
    expect(() => SeededRandom(-1), throwsRangeError);
    expect(() => SeededRandom(0x100000000), throwsRangeError);
    expect(() => SeededRandom(0, stream: -1), throwsRangeError);
    expect(() => SeededRandom(0, stream: 0x80000000), throwsRangeError);
  });
}
