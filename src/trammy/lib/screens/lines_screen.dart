import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trammy/models/gtfs/route.dart';
import 'package:trammy/screens/schedule_screen.dart';
import 'package:trammy/services/common.dart';
import 'package:trammy/services/gtfs_service.dart';

class LinesScreen extends StatefulWidget {
  @override
  State<LinesScreen> createState() => LinesScreenState();
}

class TabInfo {
  final String header;
  final IconData icon;
  final List<GTFSRoute> Function() getRoutes;
  List<GTFSRoute> filteredRoutes;

  TabInfo(this.header, this.icon, this.getRoutes, this.filteredRoutes);
}

class LinesScreenState extends State<LinesScreen>
    with SingleTickerProviderStateMixin {
  static final tabs = [
    TabInfo('Трамваи', Icons.tram, () => GTFSService.trams, GTFSService.trams),
    TabInfo(
      'Тролеи',
      Icons.directions_bus_filled,
      () => GTFSService.trolleys,
      GTFSService.trolleys,
    ),
    TabInfo(
      'Автобуси',
      Icons.directions_bus,
      () => GTFSService.buses,
      GTFSService.buses,
    ),
    TabInfo(
      'Метро',
      Icons.subway,
      () => GTFSService.subway,
      GTFSService.subway,
    ),
  ];

  bool loaded = false;
  late String lastUpdated;
  late final TabController tabController;
  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();

    GTFSService.isDataLoaded.addListener(() {
      if (GTFSService.isDataLoaded.value) {
        setState(() {
          tabs[tabController.index].filteredRoutes = tabs[tabController.index]
              .getRoutes()
              .toList();
          loaded = true;
        });
      }
    });

    tabController = TabController(length: tabs.length, vsync: this)
      ..addListener(() {
        searchController.clear();
        setState(() {
          tabs[tabController.index].filteredRoutes = tabs[tabController.index]
              .getRoutes()
              .toList();
        });
      });

    SharedPreferences.getInstance().then((prefs) {
      final settingsLastUpdated = prefs.getInt('settings_last_updated');
      if (settingsLastUpdated != null) {
        final dt = DateTime.fromMillisecondsSinceEpoch(settingsLastUpdated);
        lastUpdated =
            '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}  '
            '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

        setState(() {
          lastUpdated = lastUpdated;
        });
      }
    });
  }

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Линии'),
        centerTitle: true,
        surfaceTintColor: Theme.of(context).colorScheme.surfaceTint,
      ),
      body: Column(
        children: [
          TabBar(
            tabs: tabs.map((tab) => Tab(text: tab.header)).toList(),
            controller: tabController,
          ),

          Expanded(
            child: !loaded
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.info_outline,
                              size: 16,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Обновено на $lastUpdated',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurfaceVariant,
                                      fontWeight: FontWeight.w400,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: EdgeInsetsGeometry.fromLTRB(16, 0, 16, 10),
                        child: SearchBar(
                          hintText: 'Търсене на линия',
                          leading: const Icon(Icons.search),
                          controller: searchController,
                          padding: const WidgetStatePropertyAll<EdgeInsets>(
                            EdgeInsets.symmetric(horizontal: 16),
                          ),
                          shape: WidgetStatePropertyAll<RoundedRectangleBorder>(
                            RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onChanged: (query) {
                            final filtered = tabs[tabController.index]
                                .getRoutes()
                                .where(
                                  (route) =>
                                      (route.routeShortName!
                                          .toLowerCase()
                                          .contains(query.toLowerCase())) ||
                                      (route.routeLongName!
                                          .toLowerCase()
                                          .contains(query.toLowerCase())),
                                );

                            setState(() {
                              tabs[tabController.index].filteredRoutes =
                                  filtered.toList();
                            });
                          },
                        ),
                      ),

                      Expanded(
                        child: TabBarView(
                          controller: tabController,
                          children: tabs.asMap().entries.map((entry) {
                            final colorScheme = Theme.of(context).colorScheme;
                            final textTheme = Theme.of(context).textTheme;

                            return ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              itemCount: entry.value.filteredRoutes.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final route = entry.value.filteredRoutes[index];

                                return Material(
                                  color: colorScheme.surfaceContainerLow,
                                  borderRadius: BorderRadius.circular(16),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              ScheduleScreen(route: route),
                                        ),
                                      );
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
                                              color: colorFromHex(
                                                route.routeColor!,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              route.routeShortName ?? '?',
                                              textAlign: TextAlign.center,
                                              style: textTheme.titleSmall
                                                  ?.copyWith(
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
                                              style: textTheme.bodyLarge
                                                  ?.copyWith(
                                                    color:
                                                        colorScheme.onSurface,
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
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
