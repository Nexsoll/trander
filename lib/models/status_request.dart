// ignore_for_file: public_member_api_docs, sort_constructors_first
class StatusRequest {
  final int id;
  final String state;
  final String msg;
  final String nameSymbol;
  final double amount;
  final bool isBuy;
  StatusRequest({
    required this.id,
    required this.state,
    required this.msg,
    required this.nameSymbol,
    this.isBuy = false,
    required this.amount,
  });
  bool? get isDone => state == 'success'
      ? true
      : state == "error"
          ? false
          : null;

  StatusRequest copyWith({
    int? id,
    String? state,
    String? msg,
    String? nameSymbol,
    double? amount,
    bool? isBuy,
  }) {
    return StatusRequest(
      id: id ?? this.id,
      state: state ?? this.state,
      msg: msg ?? this.msg,
      nameSymbol: nameSymbol ?? this.nameSymbol,
      amount: amount ?? this.amount,
      isBuy: isBuy ?? this.isBuy,
    );
  }
}
