import 'dart:ui';
import 'package:ctrader_example_app/main.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/deriv_controller.dart';

class SymbolSelectionWidget extends StatelessWidget {
  final DerivController controller;

  const SymbolSelectionWidget({Key? key, required this.controller})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showSymbolSelectionSheet(context),
      child: Obx(() => Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blueAccent, width: 1.2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.symbol.value.name.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueAccent,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(Icons.arrow_drop_down, color: Colors.blueAccent),
                Text(
                  controller.period.value.name.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Colors.blueAccent,
                  ),
                ),
              ],
            ),
          )),
    );
  }

  void _showSymbolSelectionSheet(BuildContext context) {
    // Create a map to track expanded state of each asset class
    final RxMap<int, bool> expandedStates = <int, bool>{}.obs;
    // Create a scroll controller to scroll to the selected item
    final ScrollController scrollController = ScrollController();
    // To track if we need to scroll
    bool needsScroll = true;

    showModalBottomSheet(
      backgroundColor: THEME.background(),
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        return Container(
          decoration: BoxDecoration(
            color: THEME.background().withOpacity(0.9),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          ),
          padding: const EdgeInsets.all(14),
          height: MediaQuery.of(context).size.height * 0.7,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Select Symbol',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  // color: Colors.white.withOpacity(0.85),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Obx(() {
                  var assetClassesList = controller.assetClasseslList.toList();

                  // Find which asset class contains the currently selected symbol
                  int selectedAssetClassIndex = -1;
                  for (int i = 0; i < assetClassesList.length; i++) {
                    if (assetClassesList[i]
                        .symbols
                        .any((s) => s.name == controller.symbol.value.name)) {
                      selectedAssetClassIndex = i;
                      break;
                    }
                  }

                  // Initialize all asset classes as collapsed except the one containing the selected symbol
                  for (int i = 0; i < assetClassesList.length; i++) {
                    expandedStates.putIfAbsent(
                        i, () => i == selectedAssetClassIndex);
                  }

                  // Use post-frame callback to scroll to the selected item after the widget is built
                  if (needsScroll) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      // Calculate approximate position for scrolling
                      double position = 0;

                      // Add height for title and padding
                      position += 50;

                      // Add height for asset classes before the selected one
                      for (int i = 0; i < selectedAssetClassIndex; i++) {
                        position +=
                            70; // Approximate height of an asset class header with padding

                        // Add height for divider if not the last asset class
                        if (i < assetClassesList.length - 1) {
                          position += 24;
                        }
                      }

                      // Scroll to the calculated position
                      if (scrollController.hasClients &&
                          selectedAssetClassIndex >= 0) {
                        scrollController.animateTo(
                          position,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                        needsScroll = false;
                      }
                    });
                  }

                  return ListView.builder(
                    controller: scrollController,
                    itemCount: assetClassesList.length,
                    itemBuilder: (context, assetClassIndex) {
                      final assetClass = assetClassesList[assetClassIndex];
                      final symbolsInClass = assetClass.symbols
                          .where(
                            (element) => element.enabled == true,
                          )
                          .toList();
                      final isExpanded =
                          expandedStates[assetClassIndex] ?? false;

                      // Check if this asset class contains the selected symbol
                      final containsSelectedSymbol = symbolsInClass
                          .any((s) => s.name == controller.symbol.value.name);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        key: containsSelectedSymbol
                            ? ValueKey('selectedAssetClass')
                            : null,
                        children: [
                          // Asset Class Header - Now clickable
                          GestureDetector(
                            onTap: () {
                              expandedStates[assetClassIndex] = !isExpanded;
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 10, horizontal: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 8, horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.blueGrey.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _getAssetClassIcon(assetClass.name),
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      assetClass.name,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      '${symbolsInClass.length} symbols',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.white.withOpacity(0.7),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // Add an arrow icon that rotates based on expanded state
                                    Transform.rotate(
                                      angle: isExpanded
                                          ? 0
                                          : -1.5708, // 90 degrees in radians
                                      child: Icon(
                                        Icons.arrow_drop_down,
                                        color: Colors.white.withOpacity(0.8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                          // Symbols in this Asset Class - Only shown if expanded
                          if (isExpanded)
                            ...symbolsInClass.map((symbol) {
                              final isSelected =
                                  controller.symbol.value.name == symbol.name;
                              return ListTile(
                                key: isSelected
                                    ? ValueKey('selectedSymbol')
                                    : null,
                                contentPadding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                leading: Icon(
                                  Icons.trending_up,
                                  color: isSelected
                                      ? Colors.greenAccent
                                      : Colors.blueAccent,
                                ),
                                tileColor: isSelected
                                    ? Colors.blueGrey.withOpacity(0.3)
                                    : Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                title: Text(
                                  symbol.name.toUpperCase(),
                                  style: const TextStyle(
                                    // color: Colors.white,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: symbol.description != null &&
                                        symbol.description!.isNotEmpty
                                    ? Text(
                                        symbol.description!,
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontSize: 12,
                                        ),
                                      )
                                    : null,
                                trailing: isSelected
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.greenAccent,
                                        size: 18,
                                      )
                                    : Icon(
                                        Icons.arrow_forward_ios,
                                        size: 14,
                                        color: Colors.grey.shade700,
                                      ),
                                onTap: () {
                                  controller.changeSymbol(symbol);
                                  Navigator.pop(context);
                                },
                              );
                            }).toList(),

                          // Divider between asset classes
                          if (assetClassIndex < assetClassesList.length - 1)
                            Divider(
                              color: Colors.white.withOpacity(0.15),
                              thickness: 0.8,
                              height: 24,
                            ),
                        ],
                      );
                    },
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  // Helper method to determine icons for different asset classes
  IconData _getAssetClassIcon(String assetClassName) {
    switch (assetClassName.toLowerCase()) {
      case 'forex':
        return Icons.currency_exchange;
      case 'commodities':
        return Icons.diamond;
      case 'indices':
        return Icons.show_chart;
      case 'stocks':
        return Icons.candlestick_chart;
      case 'crypto':
        return Icons.currency_bitcoin;
      case 'bonds':
        return Icons.account_balance;
      case 'etf':
        return Icons.assessment;
      default:
        return Icons.category;
    }
  }
}
