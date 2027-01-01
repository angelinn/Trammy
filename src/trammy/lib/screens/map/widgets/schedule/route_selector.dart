
import 'package:flutter/material.dart';

class RouteSelector extends StatelessWidget {
  final List<String> headsigns;
  final String selected;
  final void Function(Set<String> set) onSelectionChanged;
  
  const RouteSelector({super.key, required this.headsigns, required this.selected, required this.onSelectionChanged});

  @override 
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SegmentedButton<String>(
          segments: headsigns.map(
              (headsign) => ButtonSegment<String>(
                value: headsign,
                label: Text(headsign, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ).toList(),
          selected: {selected},
          onSelectionChanged: onSelectionChanged,
        ),
      ),
    );
  }
}