
  import 'dart:collection';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;

import '../models/chart_event.dart';
import '../models/model_chart.dart';

Function(ChartEvent) buildDialog(BuildContext buildContext,HashMap<DateTime, AssetEventCollection> assetEventCollectionsMap,Function() clearCursor) {
    return (ChartEvent chartEvent) async {
      var assetEventCollection = assetEventCollectionsMap[chartEvent.dateTime];
      var assetEvents = assetEventCollection?.assetEvents;
      var modalTextFontSize = 14.0;
      var bodyTextStyle = TextStyle(
        color: Colors.white,
        fontSize: modalTextFontSize,
        fontWeight: FontWeight.normal,
      );
      var titleTextStyle = TextStyle(
        color: Colors.white,
        fontSize: modalTextFontSize,
        fontWeight: FontWeight.bold,
      );
      List<Widget> widgetList = [];
      var padding = 20;
      for (var i = 0; i < assetEvents!.length; i++) {
        var assetEvent = assetEvents[i];
        String eventTitle;
        switch (assetEvent.type) {
          case AssetEventType.ernings:
            eventTitle = 'Earnings';
            break;
          case AssetEventType.dividends:
            eventTitle = 'Dividends';
            break;
          case AssetEventType.split:
            eventTitle = 'Split';
            break;
          case AssetEventType.notice:
            eventTitle = 'Notice to the market';
            break;
        }
        eventTitle += ' - ' +
            intl.DateFormat('dd/MM/yyyy')
                .format(assetEventCollection!.dateTime);
        widgetList.add(Container(
          padding: EdgeInsets.all(padding.toDouble()),
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(eventTitle, style: titleTextStyle),
              const SizedBox(
                height: 2,
                width: double.infinity,
              ),
              Text(assetEvent.description, style: bodyTextStyle),
            ],
          ),
        ));
        widgetList.add(
            Container(color: Colors.black, height: 1, width: double.infinity));
      }
      widgetList.removeLast();
      var modalContainer = Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        mainAxisSize: MainAxisSize.min,
        children: widgetList,
      );
      await showDialog(
        context: buildContext,
        builder: (context) {
          return AlertDialog(
            backgroundColor: Colors.grey[900],
            contentPadding: const EdgeInsets.all(0),
            content: modalContainer,
          );
        },
      ).then((_) {
        clearCursor();
      });
    };
  }