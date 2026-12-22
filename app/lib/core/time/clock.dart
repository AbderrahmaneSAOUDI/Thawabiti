/// Take one reading at the start of an operation and pass it to the domain.
abstract interface class Clock {
  int nowUtcMs();
}

final class SystemClock implements Clock {
  const SystemClock();

  @override
  int nowUtcMs() => DateTime.now().millisecondsSinceEpoch;
}
