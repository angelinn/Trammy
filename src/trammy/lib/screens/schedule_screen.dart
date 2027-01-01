import 'package:flutter/material.dart';
import 'package:trammy/models/gtfs/route.dart';
import 'package:trammy/models/gtfs/stop_time.dart';
import 'package:trammy/models/gtfs/trip.dart';
import 'package:trammy/services/common.dart';
import 'package:trammy/services/gtfs_service.dart';

class ScheduleScreen extends StatefulWidget {
  final GTFSRoute route;

  const ScheduleScreen({super.key, required this.route});

  @override
  State<ScheduleScreen> createState() => ScheduleScreenState();
}

class ScheduleScreenState extends State<ScheduleScreen> {
  Map<String, List<String>> sortedStopsByHeadsign = {}; 
   Map<String, List<String>> tripIdsByHeadsign = {};

  String? selectedDirection;
  String? selectedStop;
  List<GTFSStopTimeData> stopTimes = [];
  bool isLoading = true;
  bool isLoadingTimes = false;

  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future initialize() async {
    final currentTrips = GTFSService.trips.values.where((trip) => trip.routeId == widget.route.routeId).toList();
    
    final tripIdsByHeadsign = <String, List<String>>{};
    for (final trip in currentTrips) {
      final headsign = trip.headsign?.trim();
      if (headsign == null || headsign.isEmpty) continue;
      tripIdsByHeadsign.putIfAbsent(headsign, () => []).add(trip.tripId);
    }

    List<String> headsignTripIds = tripIdsByHeadsign.values.map((v) => v.first).toList();
    final sortedStopsByTripId = await GTFSService.getSortedStopIdsByTrip(tripIds: headsignTripIds);

    final sortedStopsByHeadsign = <String, List<String>>{};
    for (final headsign in tripIdsByHeadsign.keys) {
      sortedStopsByHeadsign.putIfAbsent(headsign, () => []);
      sortedStopsByTripId[tripIdsByHeadsign[headsign]!.first]?.forEach((stopId) {
        sortedStopsByHeadsign[headsign]!.add(stopId);
      });
    }

    final selectedDirection = sortedStopsByHeadsign.keys.isNotEmpty ? sortedStopsByHeadsign.keys.first : null;
    final selectedStop = sortedStopsByHeadsign[selectedDirection]?.first;

    final stopTimes = await GTFSService.getStopTimesForSingleStop(
      tripIds: tripIdsByHeadsign[selectedDirection]!, 
      stopId: selectedStop!, date: DateTime.now());
    
    setState(() {
      this.tripIdsByHeadsign = tripIdsByHeadsign;
      this.sortedStopsByHeadsign = sortedStopsByHeadsign;
      this.selectedDirection = selectedDirection;
      this.selectedStop = selectedStop;
      this.stopTimes = stopTimes;
      isLoading = false;
    });
  }

  Future<void> onDirectionChanged(String newDirection) async {
    final stops = sortedStopsByHeadsign[newDirection] ?? const <String>[];
    final nextStop = stops.isNotEmpty ? stops.first : null;

    setState(() {
      selectedDirection = newDirection;
      selectedStop = nextStop;
      isLoadingTimes = true;
    });

    await loadStopTimes();
  }

  Future<void> onStopChanged(String? newStopId) async {
    if (newStopId == null || newStopId == selectedStop) return;

    setState(() {
      selectedStop = newStopId;
      isLoadingTimes = true;
    });

    await loadStopTimes();
  }

Future<void> loadStopTimes() async {
  final times = await GTFSService.getStopTimesForSingleStop(
    tripIds: tripIdsByHeadsign[selectedDirection]!,
    stopId: selectedStop!,
    date: DateTime.now(),
  );

  setState(() {
    stopTimes = times;
    isLoadingTimes = false;
  });
}

@override
Widget build(BuildContext context) {
  final headsigns = sortedStopsByHeadsign.keys.toList();
  final activeDirection =
      (selectedDirection != null && sortedStopsByHeadsign.containsKey(selectedDirection))
          ? selectedDirection
          : (headsigns.isNotEmpty ? headsigns.first : null);
  final stopIds = activeDirection != null
      ? (sortedStopsByHeadsign[activeDirection] ?? const <String>[])
      : const <String>[];
  final activeStopId = stopIds.contains(selectedStop)
      ? selectedStop
      : (stopIds.isNotEmpty ? stopIds.first : null);

  final routeColor = widget.route.routeColor;
  final badgeColor = (routeColor != null && routeColor.isNotEmpty)
      ? colorFromHex(routeColor)
      : Theme.of(context).colorScheme.primary;

  return Scaffold(
    appBar: AppBar(
      titleSpacing: 0,
      title: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.route.routeShortName ?? '',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.route.routeLongName ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
      centerTitle: true,
      surfaceTintColor: Theme.of(context).colorScheme.surfaceTint,
    ),
    body: isLoading
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              if (headsigns.length > 1 && activeDirection != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<String>(
                      segments: headsigns
                          .map(
                            (dir) => ButtonSegment<String>(
                              value: dir,
                              label: Text(
                                dir,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      selected: {activeDirection},
                      onSelectionChanged: (selection) {
                        onDirectionChanged(selection.first);
                      },
                    ),
                  ),
                ),
              if (stopIds.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: DropdownButtonFormField<String>(
                    value: activeStopId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Спирка',
                      border: OutlineInputBorder(),
                    ),
                    items: stopIds.map((stopId) {
                      String stopName = stopId;
                      try {
                        stopName = GTFSService.stops.firstWhere((stop) => stop.stopId == stopId).stopName ?? stopId;
                      } catch (e) {
                        DebugLogger.append('Error finding stop name for stopId $stopId: $e');
                      }

                      return DropdownMenuItem<String>(
                        value: stopId,
                        child: Text(
                          stopName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: onStopChanged,
                  ),
                ),
              Expanded(
                child: isLoadingTimes
                    ? const Center(child: CircularProgressIndicator())
                    : stopTimes.isEmpty
                        ? const Center(
                            child: Text('Няма разписание за избрания ден.'),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            itemCount: stopTimes.length,
                            itemBuilder: (context, index) {
                              final item = stopTimes[index];
                              final stopName = GTFSService.stops.firstWhere((stop) => stop.stopId == item.stopId).stopName;
                              return ListTile(
                                leading: Text(
                                  item.departureTime,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w600),
                                ),
                                title: Text(stopName!),
                                subtitle: Text('Trip: ${item.tripId}'),
                              );
                            },
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                          ),
              ),
            ],
          ),
  );
}

}
