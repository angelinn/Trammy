import 'package:flutter/material.dart';
import 'package:trammy/models/gtfs/route.dart';
import 'package:trammy/services/common.dart';

class ScheduleHeader extends StatelessWidget {
  final GTFSRoute route;

  const ScheduleHeader({super.key, required this.route});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: colorFromHex(route.routeColor!),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            route.routeShortName ?? '',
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
            route.routeLongName ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }
}
