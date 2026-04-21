import 'package:ctrader_example_app/extensions.dart';
import 'package:ctrader_example_app/widgets/deriv_chart/controller/deriv_controller.dart';
import 'package:deriv_chart/deriv_chart.dart';
import 'package:flutter/material.dart';

class TimeframeDialog extends StatelessWidget {
  final DerivController controller;
  final Function(ProtoOATrendbarPeriod) onTimeframeSelected;

  const TimeframeDialog({
    Key? key,
    required this.onTimeframeSelected,
    required this.controller,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1E2730),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Minutes',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ProtoOATrendbarPeriod.minutePeriods
                  .map(
                    (e) => _buildTimeframeButton(e),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Hours',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ProtoOATrendbarPeriod.hourlyPeriods
                  .map(
                    (e) => _buildTimeframeButton(e),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            const Text(
              'Days',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ProtoOATrendbarPeriod.dailyPeriods
                  .map(
                    (e) => _buildTimeframeButton(e),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.touch_app,
                  color: Colors.white.withOpacity(0.7),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Long press a timeframe to add or remove it from\nthe chart menu',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 10,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeframeButton(ProtoOATrendbarPeriod period) {
    final bool isSelected = controller.period == period;

    return InkWell(
      onTap: () => onTimeframeSelected(period),
      child: Container(
        width: 48,
        height: 36,
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : const Color(0xFF2D3740),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: isSelected ? Colors.blue : Colors.blue.withOpacity(0.5),
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            period.toChartName(),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
