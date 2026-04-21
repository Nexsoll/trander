import 'model_chart.dart';

String getCircleLetter(AssetEventType type) {
  switch (type) {
    case AssetEventType.ernings:
      return 'E';
    case AssetEventType.dividends:
      return 'D';
    case AssetEventType.split:
      return 'S';
    case AssetEventType.notice:
      return 'N';
    default:
      throw Exception('نوع غير معروف');
  }
}
