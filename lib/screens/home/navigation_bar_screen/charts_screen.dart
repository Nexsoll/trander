import 'dart:async';

import 'package:deriv_chart/deriv_chart.dart';
import 'package:deriv_chart/src/add_ons/drawing_tools_ui/drawing_tools_dialog.dart';
import 'package:deriv_chart/src/add_ons/indicators_ui/indicators_dialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/l10n/localizations.dart';
// import 'package:ctrader_example_app/remote/proto.dart';
import 'package:ctrader_example_app/states/app_state.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/chart_app.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/widget/timeframe_dialog.dart';
import 'package:ctrader_example_app/widgets/icon_widget.dart';
import 'package:ctrader_example_app/widgets/wrapped/wrapped_appbar.dart';

import '../../../widgets/deriv_chart/controller/deriv_controller.dart';
import '../../../widgets/side_menu.dart';

class ChartsScreen extends StatefulWidget {
  const ChartsScreen({super.key});
  static const String ROUTE_NAME = '/forex-chart';

  @override
  State<ChartsScreen> createState() => _ChartsScreenState();
}

class _ChartsScreenState extends State<ChartsScreen>
    with WidgetsBindingObserver {
  late AddOnsRepository<IndicatorConfig> _indicatorsRepo;
  late AddOnsRepository<DrawingToolConfig> _drawingToolsRepo;
  final DrawingTools _drawingTools = DrawingTools();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Initialize repositories
    _indicatorsRepo = AddOnsRepository<IndicatorConfig>(
      createAddOn: (Map<String, dynamic> map) => IndicatorConfig.fromJson(map),
      onEditCallback: (_) => showIndicatorsDialog(),
      sharedPrefKey: 'indicators_key',
    );
    _drawingToolsRepo = AddOnsRepository<DrawingToolConfig>(
      createAddOn: (Map<String, dynamic> map) =>
          DrawingToolConfig.fromJson(map),
      onEditCallback: (_) => showDrawingToolsDialog(),
      sharedPrefKey: 'drawing_tools_key',
    );
  }

  Future<void> showIndicatorsDialog() async {
    await showDialog<void>(
      context: context,
      builder: (
        BuildContext context,
      ) =>
          ChangeNotifierProvider<Repository<IndicatorConfig>>.value(
        value: _indicatorsRepo,
        child: IndicatorsDialog(),
      ),
    );
    setState(() {});
  }

  Future<void> showDrawingToolsDialog() async {
    setState(() {
      _drawingTools
        ..init()
        ..drawingToolsRepo = _drawingToolsRepo;
    });
    await showDialog<void>(
      context: context,
      builder: (
        BuildContext context,
      ) =>
          ChangeNotifierProvider<Repository<DrawingToolConfig>>.value(
        value: _drawingToolsRepo,
        child: DrawingToolsDialog(
          drawingTools: _drawingTools,
        ),
      ),
    );
    setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        print('App is in foreground');

        // التطبيق في الوضع الأمامي
        break;
      // التطبيق في المقدمة
      case AppLifecycleState.inactive:
        print('App is inactive');
        // التطبيق غير نشط (مثلاً عند فتح مركز الإشعارات)
        break;
      case AppLifecycleState.paused:
        print('App is in background');
        // التطبيق في الخلفية
        break;
      case AppLifecycleState.detached:
        print('App is detached');
        // التطبيق منفصل (تم إغلاقه)
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context)!;
    final AppState appState = context.watch<AppState>();

    if (appState.chartHeight < 120) {
      final double screenHeight = MediaQuery.of(context).size.height;
      Timer.run(() => appState.setChartHeight(screenHeight > 700 ? 250 : 180));
    }

    return Scaffold(
      appBar: WrappedAppBar(
        title: l10n.markets,
        isCenter: false,
        children: [
          GetBuilder<DerivController>(builder: (controller) {
            return Row(
              children: [
                _buildChartTypeButton(controller),
                _buildIntervalSelector(controller),
                IconWidget(
                  h: 5,
                  icon: Icons.trending_up_outlined,
                  onTap: controller.openCloseSLTP,
                ),
                IconWidget(
                  h: 5,
                  onTap: controller.toggleIsLot,
                  icon: Icons.candlestick_chart_rounded,
                ),
                IconWidget(
                  h: 5,
                  onTap: showIndicatorsDialog,
                  icon: Icons.architecture,
                ),
                IconWidget(
                  h: 5,
                  onTap: showDrawingToolsDialog,
                  icon: Icons.drive_file_rename_outline_outlined,
                ),
                const SizedBox(
                  width: 5,
                ),
                // IconWidget(
                //   h: 5,
                //   onTap: () {
                //     controller.loadData();
                //   },
                //   icon: Icons.architecture,
                // ),
              ],
            );
          }),
        ],
      ),
      drawer: const SideMenu(),
      body: Column(
        children: [
          Expanded(
              child: FullscreenChart(
            drawingTools: _drawingTools,
            drawingToolsRepo: _drawingToolsRepo,
            indicatorsRepo: _indicatorsRepo,
          ))
        ],
      ),
    );
  }

  Widget _buildIntervalSelector(DerivController controller) => Theme(
      data: ThemeData.dark(),
      child: Obx(() {
        return PopupMenuButton<ProtoOATrendbarPeriod>(
          icon: Text(
            controller.period.value.toChartName(),
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          initialValue: controller.period.value,
          offset: const Offset(0, 40),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: EdgeInsets.zero,
          elevation: 0,
          style: ButtonStyle(alignment: Alignment.center),
          // color: Colors.black.withOpacity(0.9),
          enableFeedback: false,
          tooltip: "",
          itemBuilder: (BuildContext context) =>
              <PopupMenuEntry<ProtoOATrendbarPeriod>>[
            ...controller.availableProtoTimeframes
                .map<PopupMenuItem<ProtoOATrendbarPeriod>>(
                    (ProtoOATrendbarPeriod proto) =>
                        PopupMenuItem<ProtoOATrendbarPeriod>(
                          value: proto,
                          height: 40,
                          child: Center(
                            child: Text(
                              '${proto.toChartName()}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ))
                .toList(),
            const PopupMenuItem<ProtoOATrendbarPeriod>(
              value: ProtoOATrendbarPeriod.undefined,
              height: 40,
              child: Center(
                child: Icon(Icons.settings, color: Colors.white),
              ),
            ),
          ],
          onSelected: (ProtoOATrendbarPeriod? value) {
            if (value != null) {
              if (value == ProtoOATrendbarPeriod.undefined) {
                showTimeframePickerDialog(context, controller);
                return;
              }
              controller.onChangePeriod(value);
            }
          },
        );
      }));

  void showTimeframePickerDialog(
      BuildContext context, DerivController controller) {
    showDialog(
      context: context,
      builder: (context) => TimeframeDialog(
        controller: controller,
        onTimeframeSelected: (timeframe) {
          print('Selected timeframe: $timeframe');
          controller.onChangePeriod(timeframe);
          // You can also close the dialog here if you want
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Container _buildChartTypeButton(DerivController controller) => Container(
        child: Obx(() {
          ChartStyle currentStyle = controller.style.value;
          return IconWidget(
            icon: currentStyle == ChartStyle.line
                ? Icons.show_chart
                : currentStyle == ChartStyle.candles
                    ? Icons.insert_chart
                    : currentStyle == ChartStyle.hollow
                        ? Icons.insert_chart_outlined_outlined
                        : Icons.add_chart,
            color: Colors.white,
            h: 0,
            onTap: controller.toggleChartStyle,
          );
        }),
      );
}
