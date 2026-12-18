import 'dart:math';

final Random _random = Random();

/// Short unique id: current time plus a random suffix, both in base 36.
String newId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final suffix = _random.nextInt(0x7fffffff).toRadixString(36);
  return '$time$suffix';
}
