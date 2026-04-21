// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class CandleStickChartData {
  CandleStickChartData({
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    this.dateTime,
    this.volume,
  });
  double open;
  double high;
  double low;
  double close;
  DateTime? dateTime;
  double? volume;
  bool get isBull => open <= close;

  bool operator ==(covariant CandleStickChartData other) {
    if (identical(this, other)) return true;

    return other.open == open &&
        other.high == high &&
        other.low == low &&
        other.close == close &&
        other.dateTime == dateTime &&
        other.volume == volume;
  }

  int get hashCode {
    return open.hashCode ^
        high.hashCode ^
        low.hashCode ^
        close.hashCode ^
        dateTime.hashCode ^
        volume.hashCode;
  }

  CandleStickChartData copyWith({
    double? open,
    double? high,
    double? low,
    double? close,
    DateTime? dateTime,
    double? volume,
  }) {
    return CandleStickChartData(
      open: open ?? this.open,
      high: high ?? this.high,
      low: low ?? this.low,
      close: close ?? this.close,
      dateTime: dateTime ?? this.dateTime,
      volume: volume ?? this.volume,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'open': open,
      'high': high,
      'low': low,
      'close': close,
      'dateTime': dateTime?.millisecondsSinceEpoch,
      'volume': volume,
    };
  }

  factory CandleStickChartData.fromMap(Map<String, dynamic> map) {
    return CandleStickChartData(
      open: map['open'] as double,
      high: map['high'] as double,
      low: map['low'] as double,
      close: map['close'] as double,
      dateTime: map['dateTime'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['dateTime'] as int)
          : null,
      volume: map['volume'] != null ? map['volume'] as double : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory CandleStickChartData.fromJson(String source) =>
      CandleStickChartData.fromMap(json.decode(source) as Map<String, dynamic>);

  @override
  String toString() {
    return 'CandleStickChartData(open: $open, high: $high, low: $low, close: $close, dateTime: $dateTime, volume: $volume)';
  }
}
