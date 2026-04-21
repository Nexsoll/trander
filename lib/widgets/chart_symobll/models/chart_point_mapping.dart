import 'package:ctrader_example_app/widgets/chart_symobll/models/chart_event.dart';

class ChartPointMapping {
  ChartPointMapping({
    required this.from,
    required this.to,
  });

  final double from;
  final double to;
}

class ChartEventWithMappings {
  ChartEventWithMappings({
    required this.chartEventGroup,
    required this.mapping,
  });
  final ChartEvent chartEventGroup;
  final ChartPointMapping mapping;
}
