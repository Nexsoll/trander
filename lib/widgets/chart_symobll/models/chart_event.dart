class ChartEvent {
  ChartEvent({
    required this.dateTime,
    required this.circleText,
    required this.fn,
  });

  final DateTime dateTime;
  final String circleText;
  final void Function(ChartEvent eg) fn;

  @override // Added @override annotation
  bool operator ==(Object o) {
    // Changed parameter type to Object
    return o is ChartEvent &&
        dateTime == o.dateTime &&
        circleText == o.circleText &&
        fn == o.fn;
  }

  @override // Added @override annotation
  int get hashCode => Object.hash(
        // Using Object.hash for better hash code generation
        dateTime,
        circleText,
        fn,
      );
}
