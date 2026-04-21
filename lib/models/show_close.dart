// ignore_for_file: public_member_api_docs, sort_constructors_first
class ShowClose {
  static final ShowClose instance = ShowClose._internal();
  bool _isShow = true;

  ShowClose._internal();

  bool get isShow => _isShow;
  List<ErrorModel> _itemsErrors = [];
  List<ErrorModel> get itemsError => _itemsErrors;

  void setErrors(ErrorModel Error) {
    _itemsErrors.add(Error);
  }

  void clearErrors() {
    _itemsErrors.clear();
  }

  void setIsShow(bool value) {
    _isShow = value;
  }
}

class ErrorModel {
  final int id;
  final String title;
  String? message;
  ErrorModel({
    required this.id,
    required this.title,
    this.message,
  });
}
