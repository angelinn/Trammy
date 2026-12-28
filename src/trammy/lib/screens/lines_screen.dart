import 'package:flutter/material.dart';
import 'package:trammy/screens/schedule_screen.dart';
import 'package:trammy/services/common.dart';
import 'package:trammy/services/gtfs_service.dart';

class LinesScreen extends StatefulWidget {
  @override
  State<LinesScreen> createState() => LinesScreenState();
}

class LinesScreenState extends State<LinesScreen> {
  static final tabs = [
    ('Трамваи', Icons.tram, () => GTFSService.trams),
    ('Тролеи', Icons.directions_bus_filled, () => GTFSService.trolleys),
    ('Автобуси', Icons.directions_bus, () => GTFSService.buses),
    ('Метро', Icons.subway, () => GTFSService.subway),
  ];

  String formatRouteName(String rawName) {
    final parts = rawName.split(' - ').map((p) => p.trim()).toList();

    if (parts.length == 3 &&
        parts.first.toLowerCase() == parts.last.toLowerCase()) {
      return '${parts[0]} – ${parts[1]}';
    }

    return rawName;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Линии'),
          centerTitle: true,
          surfaceTintColor: Theme.of(context).colorScheme.surfaceTint,
        ),
        body: Column(
          children: [
            TabBar(tabs: tabs.map((tab) => Tab(text: tab.$1)).toList()),
            Expanded(
              child: ValueListenableBuilder<bool>(
                valueListenable: GTFSService.isDataLoaded,
                builder: (context, loaded, child) {
                  if (!loaded) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  return TabBarView(
                    children: tabs.asMap().entries.map((entry) {
                      final tab = entry.value;
                      final routes = tab.$3();
                      final colorScheme = Theme.of(context).colorScheme;
                      final textTheme = Theme.of(context).textTheme;

                      return ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: routes.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final route = routes[index];

                          return Material(
                            color: colorScheme.surfaceContainerLow,
                            borderRadius: BorderRadius.circular(16),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () {
                                Navigator.of(context).push(MaterialPageRoute(
                                  builder: (context) => ScheduleScreen(route: route)
                                ));
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      constraints: const BoxConstraints(
                                        minWidth: 52,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorFromHex(route.routeColor!),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        route.routeShortName ?? '?',
                                        textAlign: TextAlign.center,
                                        style: textTheme.titleSmall?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    // Route name
                                    Expanded(
                                      child: Text(
                                        route.routeLongName != null
                                            ? formatRouteName(
                                                route.routeLongName!,
                                              )
                                            : '',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.bodyLarge?.copyWith(
                                          color: colorScheme.onSurface,
                                          height: 1.25,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    // Subtle chevron
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: colorScheme.onSurfaceVariant,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
