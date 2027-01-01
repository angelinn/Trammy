import 'package:flutter/material.dart';
import 'package:trammy/models/gtfs/route.dart';
import 'package:trammy/models/gtfs/stop_time.dart';
import 'package:trammy/models/gtfs/trip.dart';
import 'package:trammy/screens/map/widgets/schedule/route_selector.dart';
import 'package:trammy/screens/map/widgets/schedule/schedule_header.dart';
import 'package:trammy/screens/map/widgets/schedule/stop_times_list.dart';
import 'package:trammy/screens/map/widgets/schedule/stops_dropdown.dart';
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
    final currentTrips = GTFSService.trips.values
        .where((trip) => trip.routeId == widget.route.routeId)
        .toList();

    final tripIdsByHeadsign = <String, List<String>>{};
    for (final trip in currentTrips) {
      final headsign = trip.headsign?.trim();
      if (headsign == null || headsign.isEmpty) continue;
      tripIdsByHeadsign.putIfAbsent(headsign, () => []).add(trip.tripId);
    }

    List<String> headsignTripIds = tripIdsByHeadsign.values
        .map((v) => v.first)
        .toList();
    final sortedStopsByTripId = await GTFSService.getSortedStopIdsByTrip(
      tripIds: headsignTripIds,
    );

    final sortedStopsByHeadsign = <String, List<String>>{};
    for (final headsign in tripIdsByHeadsign.keys) {
      sortedStopsByHeadsign.putIfAbsent(headsign, () => []);
      sortedStopsByTripId[tripIdsByHeadsign[headsign]!.first]?.forEach((
        stopId,
      ) {
        sortedStopsByHeadsign[headsign]!.add(stopId);
      });
    }

    final selectedDirection = sortedStopsByHeadsign.keys.isNotEmpty
        ? sortedStopsByHeadsign.keys.first
        : null;
    final selectedStop = sortedStopsByHeadsign[selectedDirection]?.first;

    final stopTimes = await GTFSService.getStopTimesForSingleStop(
      tripIds: tripIdsByHeadsign[selectedDirection]!,
      stopId: selectedStop!,
      date: DateTime.now(),
    );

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
        (selectedDirection != null &&
            sortedStopsByHeadsign.containsKey(selectedDirection))
        ? selectedDirection
        : (headsigns.isNotEmpty ? headsigns.first : null);
    final stopIds = activeDirection != null
        ? (sortedStopsByHeadsign[activeDirection] ?? const <String>[])
        : const <String>[];
    final activeStopId = stopIds.contains(selectedStop)
        ? selectedStop
        : (stopIds.isNotEmpty ? stopIds.first : null);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: ScheduleHeader(route: widget.route),
        centerTitle: true,
        surfaceTintColor: Theme.of(context).colorScheme.surfaceTint,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (headsigns.length > 1 && activeDirection != null)
                  RouteSelector(
                    headsigns: headsigns,
                    selected: activeDirection,
                    onSelectionChanged: (selection) {
                      onDirectionChanged(selection.first);
                    },
                  ),
                if (stopIds.isNotEmpty)
                  StopsDropdown(
                    activeStopId: activeStopId,
                    stopIds: stopIds,
                    onStopChanged: onStopChanged,
                  ),
                Expanded(
                  child: isLoadingTimes
                      ? const Center(child: CircularProgressIndicator())
                      : StopTimesList(stopTimes: stopTimes),
                ),
              ],
            ),
    );
  }
}
