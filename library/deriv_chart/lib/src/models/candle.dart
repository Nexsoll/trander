import 'package:deriv_chart/src/models/tick.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Candle class.
@immutable
class Candle extends Tick with EquatableMixin {
  /// Initializes a candle class.
  const Candle({
    required int epoch,
    required this.high,
    required this.low,
    required this.open,
    required this.close,
    this.ask,
    this.bid,
    int? currentEpoch,
  })  : currentEpoch = currentEpoch ?? epoch,
        super(epoch: epoch, quote: close);

  /// Initializes a candle class with only the given parameters or non given.
  const Candle.noParam(
    int epoch,
    double open,
    double close,
    double high,
    double ask,
    double bid,
    double low, {
    int? currentEpoch,
  }) : this(
          ask: ask,
          bid: bid,
          epoch: epoch,
          open: open,
          close: close,
          high: high,
          low: low,
          currentEpoch: currentEpoch,
        );

  /// Ask value
  @override
  final double? ask;

  /// Bid value.
  @override
  final double? bid;

  /// High value
  @override
  final double high;

  /// Low value.
  @override
  final double low;

  /// Open value.
  @override
  final double open;

  /// Close value.
  @override
  final double close;

  /// The current time value of candle (it is the current time of the candle
  /// rather than start of it).
  final int currentEpoch;

  /// Creates a copy of this object.
  Candle copyWith({
    int? epoch,
    double? high,
    double? low,
    double? open,
    double? close,
    double? ask,
    double? bid,
    int? currentEpoch,
  }) =>
      Candle(
        epoch: epoch ?? this.epoch,
        high: high ?? this.high,
        low: low ?? this.low,
        open: open ?? this.open,
        close: close ?? this.close,
        ask: ask ?? ask,
        bid: bid,
        currentEpoch: currentEpoch ?? this.currentEpoch,
      );
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'ask': ask,
      'bid': bid,
      'high': high,
      'low': low,
      'open': open,
      'close': close,
      'epoch': epoch,
      'currentEpoch': currentEpoch,
    };
  }

  factory Candle.fromMap(Map<String, dynamic> map) {
    return Candle(
      ask: _tryParseDouble(map['ask']),
      bid: _tryParseDouble(map['bid']),
      high: _tryParseDouble(map['high']) ?? 0.0,
      low: _tryParseDouble(map['low']) ?? 0.0,
      open: _tryParseDouble(map['open']) ?? 0.0,
      close: _tryParseDouble(map['close']) ?? 0.0,
      epoch: _tryParseInt(map['epoch']) ?? 0,
      currentEpoch: _tryParseInt(map['currentEpoch']) ?? 0,
    );
  }

  static double? _tryParseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static int? _tryParseInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  @override
  String toString() =>
      'Candle(epoch: $epoch, high: $high, low: $low, open: $open, close:  '
      '$close, currentEpoch: $currentEpoch bid: $bid, ask: $ask,)';

  @override
  List<Object> get props =>
      <Object>[epoch, open, close, high, low, ask ?? 0, bid ?? 0];
}
