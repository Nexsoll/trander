// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:deriv_chart/deriv_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

List<ProtoOATrendbarPeriod> get itemsCircularMenu =>
    ProtoOATrendbarPeriod.values
        .where((element) =>
            element == ProtoOATrendbarPeriod.m1 ||
            element == ProtoOATrendbarPeriod.m5 ||
            element == ProtoOATrendbarPeriod.m15 ||
            element == ProtoOATrendbarPeriod.m30 ||
            element == ProtoOATrendbarPeriod.h1 ||
            element == ProtoOATrendbarPeriod.h4 ||
            element == ProtoOATrendbarPeriod.d1 ||
            element == ProtoOATrendbarPeriod.w1 ||
            element == ProtoOATrendbarPeriod.mn1)
        .toList();

List<CircularModel> circularItems(BuildContext context) {
  var controller = Get.find<DerivController>();
  ChartStyle currentStyle = controller.style.value;
  return [
    ...itemsCircularMenu.map((e) {
      return CircularModel(
          period: e,
          onTap: () {
            controller.onChangePeriod(e);
          },
          child: Text(
            e.toChartName(),
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          isIcon: false);
    }).toList(),
    CircularModel(
      period: ProtoOATrendbarPeriod.undefined,
      child: Icon(
        currentStyle == ChartStyle.line
            ? Icons.show_chart
            : currentStyle == ChartStyle.candles
                ? Icons.insert_chart
                : currentStyle == ChartStyle.hollow
                    ? Icons.insert_chart_outlined_outlined
                    : Icons.add_chart,
        color: Colors.white,
      ),
      onTap: () => controller.toggleChartStyle(),
      isIcon: true,
    ),
    CircularModel(
      period: ProtoOATrendbarPeriod.undefined,
      child: const Icon(
        Icons.switch_right_rounded,
        color: Colors.white,
      ),
      isIcon: true,
      onTap: () => controller.toggleIsLot(),
    ),
    CircularModel(
      period: ProtoOATrendbarPeriod.undefined,
      child: const Icon(
        Icons.architecture,
        color: Colors.white,
      ),
      isIcon: true,
      // onTap: () => controller.addOrCancelPointer(context),
    ),
    CircularModel(
      period: ProtoOATrendbarPeriod.undefined,
      child: const Icon(
        Icons.timelapse_sharp,
        color: Colors.white,
      ),
      isIcon: true,
      onTap: () {
        // controller.toggleIsLot();
      },
    ),
    CircularModel(
      period: ProtoOATrendbarPeriod.undefined,
      child: const Icon(
        Icons.copy,
        color: Colors.white,
      ),
      isIcon: true,
    ),
  ];
}
