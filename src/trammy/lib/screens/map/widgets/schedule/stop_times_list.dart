import 'package:flutter/material.dart';
import 'package:trammy/models/gtfs/stop_time.dart';
import 'package:trammy/services/gtfs_service.dart';

class StopTimesList extends StatelessWidget {
  final List<GTFSStopTimeData> stopTimes;

  const StopTimesList({super.key, required this.stopTimes});

  @override
  Widget build(BuildContext context) {
    return stopTimes.isEmpty
      ? const Center(child: Text('Няма разписание за избрания ден.'))
      : ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      itemCount: stopTimes.length,
      itemBuilder: (context, index) {
        final item = stopTimes[index];
        final stopName = GTFSService.stops
            .firstWhere((stop) => stop.stopId == item.stopId)
            .stopName;
        return ListTile(
          leading: Text(
            item.departureTime,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          title: Text(stopName!),
          subtitle: Text('Trip: ${item.tripId}'),
        );
      },
      separatorBuilder: (_, __) => const Divider(height: 1),
    );
  }
}
