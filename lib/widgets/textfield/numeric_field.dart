import 'package:ctrader_example_app/main.dart';
import 'package:flutter/material.dart';

class NumericField extends StatefulWidget {
  const NumericField({
    super.key,
    required this.value,
    this.textStyle,
    this.height,
    this.decimals,
    this.showBorder = true,
    this.showIcons = false,
    this.underLineColor,
    this.desIncrment,
    this.isRead = false,
    this.incrment,
    required this.onChange,
  });

  final String value;
  final int? decimals;
  final TextStyle? textStyle;
  final Function()? incrment;
  final Function()? desIncrment;
  final Color? underLineColor;
  final double? height;
  final bool showBorder;
  final bool isRead;
  final bool showIcons;
  final void Function(double value) onChange;

  @override
  State<NumericField> createState() => _NumericFieldState();
}

class _NumericFieldState extends State<NumericField> {
  final TextEditingController _controller = TextEditingController();
  bool _isEditing = false;

  @override
  Widget build(BuildContext context) {
    _updateVisualText();

    return Container(
      height: widget.height ?? 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border:
            widget.showBorder ? Border.all(color: THEME.inputBorder()) : null,
        borderRadius: BorderRadius.circular(2),
      ),
      child: TextField(
        controller: _controller,
        autocorrect: false,
        readOnly: widget.isRead,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: widget.textStyle ?? THEME.texts.input,
        keyboardType: TextInputType.number,
        expands: true,
        minLines: null,
        maxLines: null,
        decoration: InputDecoration(
            prefixIcon: !widget.showIcons
                ? null
                : InkWell(
                    child: Icon(
                      Icons.remove,
                      size: 20,
                    ),
                    onTap: widget.desIncrment),
            suffixIcon: !widget.showIcons
                ? null
                : InkWell(
                    child: Icon(
                      Icons.add,
                      size: 20,
                    ),
                    onTap: widget.incrment,
                  ),
            enabledBorder: !widget.showIcons
                ? InputBorder.none
                : UnderlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      style: BorderStyle.solid,
                      color: widget.underLineColor ?? Colors.white,
                    )),
            contentPadding:
                !widget.showIcons ? EdgeInsets.zero : EdgeInsets.all(10)),
        onTap: _startEditing,
        onEditingComplete: _finishedEditing,
        onTapOutside: (PointerDownEvent p) => _finishedEditing(),
      ),
    );
  }

  void _startEditing() {
    _isEditing = true;
    _controller.text = _controller.text.replaceAll(RegExp('[^0-9.]'), '');
  }

  void _finishedEditing() {
    if (!_isEditing) return;

    FocusManager.instance.primaryFocus?.unfocus();
    _isEditing = false;

    final String value = _controller.text.replaceAll(RegExp('[^0-9.]'), '');
    widget.onChange(double.tryParse(value) ?? 0.0);
  }

  void _updateVisualText() {
    if (!_isEditing) {
      _controller.text = widget.value;
    }
  }
}
