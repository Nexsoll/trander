part of 'chart.dart';

class _ChartStateMobile extends _ChartState {
  double _bottomSectionHeight = 0;
  bool isShow = false;
  TapDownDetails? tapPosition;
  @override
  void initState() {
    super.initState();

    _bottomSectionHeight =
        _getBottomIndicatorsSectionHeightFraction(widget.bottomConfigs.length);

    // Add listener for drawing tool changes
    // widget.drawingTools?.onDrawingToolSelectionChanged = () {
    //   if (mounted) {
    //     setState(() {
    //       // Reset tap position and show state when drawing tool is cleared
    //       if (widget.drawingTools?.selectedDrawingTool == null) {
    //         tapPosition = null;
    //         isShow = false;
    //       }
    //     });
    //   }
    // };
  }

  @override
  void didUpdateWidget(covariant Chart oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.bottomConfigs.length != widget.bottomConfigs.length) {
      _bottomSectionHeight = _getBottomIndicatorsSectionHeightFraction(
        widget.bottomConfigs.length,
      );
    }

    // Update listener when widget changes
    if (oldWidget.drawingTools != widget.drawingTools) {
      widget.drawingTools?.onDrawingToolSelectionChanged = () {
        if (mounted) {
          setState(() {
            if (widget.drawingTools?.selectedDrawingTool == null) {
              tapPosition = null;
              isShow = false;
            } else {
              isShow = false;
            }
          });
        }
      };
    }
  }

  @override
  Widget buildChartsLayout(
    BuildContext context,
    List<Series>? overlaySeries,
    List<Series>? bottomSeries,
  ) {
    final Duration currentTickAnimationDuration =
        widget.currentTickAnimationDuration ?? _defaultDuration;

    final Duration quoteBoundsAnimationDuration =
        widget.quoteBoundsAnimationDuration ?? _defaultDuration;

    List<Widget> getBottomIndicatorsList(BuildContext context) =>
        widget.indicatorsRepo!.items
            .mapIndexed((int index, IndicatorConfig config) {
          if (config.isOverlay) {
            return const SizedBox.shrink();
          }

          final Series series = config.getSeries(
            IndicatorInput(
              widget.mainSeries.input,
              widget.granularity,
            ),
          );
          final Repository<IndicatorConfig>? repository = widget.indicatorsRepo;

          // TODO(Ramin): Use the key (type + number) once it's implemented.
          final int indexInBottomConfigs =
              referenceIndexOf(widget.bottomConfigs, config);

          final Widget bottomChart = BottomChartMobile(
            series: series,
            isHidden: repository?.getHiddenStatus(index) ?? false,
            granularity: widget.granularity,
            pipSize: config.pipSize,
            title:
                '${config.shortTitle} ${config.number > 0 ? config.number : ''}'
                ' (${config.configSummary})',
            currentTickAnimationDuration: currentTickAnimationDuration,
            quoteBoundsAnimationDuration: quoteBoundsAnimationDuration,
            bottomChartTitleMargin:
                const EdgeInsets.only(left: Dimens.margin04),
            onHideUnhideToggle: () =>
                _onIndicatorHideToggleTapped(repository, index),
            onSwap: (int offset) => _onSwap(
                config, widget.bottomConfigs[indexInBottomConfigs + offset]),
            showMoveUpIcon:
                bottomSeries!.length > 1 && indexInBottomConfigs != 0,
            showMoveDownIcon: bottomSeries.length > 1 &&
                indexInBottomConfigs != bottomSeries.length - 1,
            showFrame: context.read<ChartConfig>().chartAxisConfig.showFrame,
          );

          return (repository?.getHiddenStatus(index) ?? false)
              ? bottomChart
              : Expanded(
                  child: bottomChart,
                );
        }).toList();

    final List<Series> overlaySeries = <Series>[];

    if (widget.indicatorsRepo != null) {
      for (int i = 0; i < widget.indicatorsRepo!.items.length; i++) {
        final IndicatorConfig config = widget.indicatorsRepo!.items[i];
        if (widget.indicatorsRepo!.getHiddenStatus(i) || !config.isOverlay) {
          continue;
        }

        overlaySeries.add(config.getSeries(
          IndicatorInput(
            widget.mainSeries.input,
            widget.granularity,
          ),
        ));
      }
    }

    return LayoutBuilder(builder: (
      BuildContext context,
      BoxConstraints constraints,
    ) {
      // print(widget.drawingTools?.isDrawingMoving);
      final List<Widget> bottomIndicatorsList =
          getBottomIndicatorsList(context);
      return Column(
        children: <Widget>[
          Expanded(
            child: Stack(
              children: <Widget>[
                if (context.read<ChartConfig>().chartAxisConfig.showFrame)
                  _buildMainChartFrame(context),
                MainChart(
                  drawingTools: widget.drawingTools,
                  controller: _controller,
                  mainSeries: widget.mainSeries,
                  overlaySeries: overlaySeries,
                  annotations: widget.annotations,
                  markerSeries: widget.markerSeries,
                  pipSize: widget.pipSize,
                  onCrosshairAppeared: widget.onCrosshairAppeared,
                  onQuoteAreaChanged: widget.onQuoteAreaChanged,
                  isLive: widget.isLive,
                  showLoadingAnimationForHistoricalData: !widget.dataFitEnabled,
                  showDataFitButton:
                      widget.showDataFitButton ?? widget.dataFitEnabled,
                  showScrollToLastTickButton:
                      widget.showScrollToLastTickButton ?? true,
                  opacity: widget.opacity,
                  chartAxisConfig: widget.chartAxisConfig,
                  verticalPaddingFraction: widget.verticalPaddingFraction,
                  showCrosshair: widget.showCrosshair,
                  child: Positioned.fill(
                    right: 60,
                    bottom: 40,
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTapUp:
                          widget.drawingTools?.selectedDrawingTool == null ||
                                  widget.drawingTools?.isDrawingMoving == false
                              ? (p0) {
                                  if (isShow) {
                                    setState(() {
                                      tapPosition = null;
                                      isShow = !isShow;
                                    });
                                    return;
                                  }
                                  setState(() {
                                    tapPosition = TapDownDetails(
                                        globalPosition: p0.globalPosition,
                                        localPosition: p0.localPosition);
                                    isShow = !isShow;
                                  });
                                }
                              : null,
                    ),
                  ),
                  onCrosshairDisappeared: () {
                    widget.onCrosshairDisappeared?.call();
                    setState(() {
                      tapPosition = null;
                      isShow = !isShow;
                    });
                  },
                  onCrosshairHover: _onCrosshairHover,
                  loadingAnimationColor: widget.loadingAnimationColor,
                  currentTickAnimationDuration: currentTickAnimationDuration,
                  quoteBoundsAnimationDuration: quoteBoundsAnimationDuration,
                  showCurrentTickBlinkAnimation:
                      widget.showCurrentTickBlinkAnimation ?? true,
                ),
                if (widget.circularItems != null && tapPosition != null)
                  Positioned(
                      left: tapPosition!.globalPosition.dx - 120,
                      top: tapPosition!.globalPosition.dy - 230,
                      child: Stack(
                        children: [
                          CircularMenu(
                            menuItems: widget.circularItems ?? [],
                            onClose: () {
                              setState(() {
                                tapPosition = null;
                                isShow = !isShow;
                              });
                            },
                            period: widget.period,
                          ),
                          // widget.menuCircle!,
                          Positioned.fill(
                              left: 50,
                              right: 50,
                              top: 50,
                              bottom: 50,
                              child: InkWell(
                                hoverColor: Colors.white.withOpacity(0.0),
                                onTap: () {
                                  setState(() {
                                    tapPosition = null;
                                    isShow = !isShow;
                                  });
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                ),
                              ))
                        ],
                      )),
                Align(
                  alignment: Alignment.topLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: Dimens.margin08,
                      right: Dimens.margin08,
                      bottom: Dimens.margin04,
                      top: Dimens.margin04 + 100,
                    ),
                    child: _buildOverlayIndicatorsLabels(),
                  ),
                ),
              ],
            ),
          ),
          if (context.read<ChartConfig>().chartAxisConfig.showFrame &&
              bottomIndicatorsList.isNotEmpty)
            Divider(
              height: 0.5,
              thickness: 1,
              color: context.read<ChartTheme>().hoverColor,
            ),
          if (_isAllBottomIndicatorsHidden)
            ...bottomIndicatorsList
          else
            SizedBox(
              height: _bottomSectionHeight * constraints.maxHeight,
              child: Column(children: bottomIndicatorsList),
            ),
        ],
      );
    });
  }

  Widget _buildMainChartFrame(BuildContext context) => Container(
        constraints: const BoxConstraints.expand(),
        child: MobileChartFrameDividers(
          color: Colors.grey,
          rightPadding: (context.read<XAxisModel>().rightPadding ?? 0) +
              _chartTheme.gridStyle.labelHorizontalPadding,
        ),
      );

  int referenceIndexOf(List<dynamic> list, dynamic element) {
    for (int i = 0; i < list.length; i++) {
      if (identical(list[i], element)) {
        return i;
      }
    }
    return -1;
  }

  void _onIndicatorHideToggleTapped(
    Repository<IndicatorConfig>? repository,
    int index,
  ) {
    repository?.updateHiddenStatus(
      index: index,
      hidden: !repository.getHiddenStatus(index),
    );
  }

  double _getBottomIndicatorsSectionHeightFraction(int bottomIndicatorsCount) =>
      1 - (0.65 - 0.125 * (bottomIndicatorsCount - 1));

  bool get _isAllBottomIndicatorsHidden {
    bool isAllHidden = true;
    for (int i = 0; i < widget.indicatorsRepo!.items.length; i++) {
      if (!widget.indicatorsRepo!.items[i].isOverlay &&
          !(widget.indicatorsRepo?.getHiddenStatus(i) ?? false)) {
        isAllHidden = false;
      }
    }
    return isAllHidden;
  }

  Widget _buildOverlayIndicatorsLabels() {
    final List<Widget> overlayIndicatorsLabels = <Widget>[];
    if (widget.indicatorsRepo != null) {
      for (int i = 0; i < widget.indicatorsRepo!.items.length; i++) {
        final IndicatorConfig config = widget.indicatorsRepo!.items[i];
        if (!config.isOverlay) {
          continue;
        }

        overlayIndicatorsLabels.add(
          Padding(
            padding: const EdgeInsets.only(bottom: Dimens.margin04),
            child: IndicatorLabelMobile(
              title:
                  '${config.shortTitle} ${config.number > 0 ? config.number : ''}'
                  ' (${config.configSummary})',
              showMoveUpIcon: false,
              showMoveDownIcon: false,
              isHidden: widget.indicatorsRepo?.getHiddenStatus(i) ?? false,
              onHideUnhideToggle: () {
                _onIndicatorHideToggleTapped(widget.indicatorsRepo, i);
              },
            ),
          ),
        );
      }
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: overlayIndicatorsLabels,
      ),
    );
  }
}
