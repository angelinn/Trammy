import 'package:flutter/material.dart';
import 'package:trammy/models/gtfs/route.dart';
import 'package:trammy/models/gtfs/stop.dart';
import 'package:trammy/screens/map/widgets/lines/last_updated_text.dart';
import 'package:trammy/screens/map/widgets/lines/line_card.dart';
import 'package:trammy/screens/map/widgets/lines/line_search_bar.dart';
import 'package:trammy/services/common.dart';
import 'package:trammy/services/gtfs_service.dart';

class LinesScreen extends StatefulWidget {
  const LinesScreen({super.key});

  @override
  State<LinesScreen> createState() => LinesScreenState();
}

class TabInfo {
  final TransportType transportType;
  final List<GTFSRoute> Function() getRoutes;
  List<GTFSRoute> filteredRoutes = [];

  TabInfo(this.transportType, this.getRoutes);
}

class LinesScreenState extends State<LinesScreen> with SingleTickerProviderStateMixin {
  static final tabs = [
    TabInfo(TransportType.tram, () => GTFSService.trams),
    TabInfo(TransportType.trolley, () => GTFSService.trolleys),
    TabInfo(TransportType.bus, () => GTFSService.buses),
    TabInfo(TransportType.subway, () => GTFSService.subway)
  ];

  bool loaded = false;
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
  }

  void onSearchChanged(String query) {
    final filtered = tabs[tabController.index].getRoutes().where(
      (route) =>
          (route.routeShortName!.toLowerCase().contains(query.toLowerCase())) ||
          (route.routeLongName!.toLowerCase().contains(query.toLowerCase())),
    );

    setState(() {
      tabs[tabController.index].filteredRoutes = filtered.toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Линии'),
            LastUpdatedText()
          ],
        ),
        centerTitle: true,
        surfaceTintColor: Theme.of(context).colorScheme.surfaceTint,
      ),
      body: Column(
        children: [
          TabBar(
            labelPadding: const EdgeInsets.symmetric(horizontal: 6),
            tabs: tabs.map((tab) => Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (tabController.index == tabs.indexOf(tab))
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: transportTypeToColor(tab.transportType),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(transportTypeToString(tab.transportType), maxLines: 1, softWrap: false),
                ],
              )
            )).toList(),
            controller: tabController,
          ),

          Expanded(
            child: !loaded
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      LineSearchBar(
                        controller: searchController,
                        onChanged: onSearchChanged,
                      ),

                      Expanded(
                        child: TabBarView(
                          controller: tabController,
                          children: tabs.asMap().entries.map((entry) {
                            return ListView.separated(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                              itemCount: entry.value.filteredRoutes.length,
                              separatorBuilder: (context, index) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final route = entry.value.filteredRoutes[index];
                                return LineCard(route: route);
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
