import 'package:flutter/material.dart';
import 'package:trammy/services/common.dart';
import 'package:trammy/services/gtfs_service.dart';

class StopsDropdown extends StatelessWidget {
  final String? activeStopId;
  final List<String> stopIds;
  final ValueChanged<String?> onStopChanged;

  const StopsDropdown({super.key, required this.activeStopId,
    required this.stopIds, required this.onStopChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: DropdownButtonFormField<String>(
        initialValue: activeStopId,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Спирка',
          border: OutlineInputBorder(),
        ),
        items: stopIds.map((stopId) {
          String stopName = stopId;

          try {
            stopName = GTFSService.stops
                        .firstWhere((stop) => stop.stopId == stopId)
                        .stopName ?? stopId;
          } catch (e) {
            DebugLogger.append('Error finding stop name for stopId $stopId: $e');
          }

          return DropdownMenuItem<String>(
            value: stopId,
            child: Text(stopName, maxLines: 1, overflow: TextOverflow.ellipsis),
          );
        }).toList(),

        onChanged: onStopChanged,
      ),
    );
  }
}
