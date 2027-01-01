import 'package:flutter/material.dart';
import 'package:trammy/models/gtfs/route.dart';
import 'package:trammy/screens/map/widgets/lines/last_updated_text.dart';
import 'package:trammy/screens/map/widgets/lines/line_card.dart';
import 'package:trammy/screens/map/widgets/lines/line_search_bar.dart';
import 'package:trammy/services/gtfs_service.dart';

class LinesScreen extends StatefulWidget {
  const LinesScreen({super.key});
  
  @override
  State<LinesScreen> createState() => LinesScreenState();
}

class TabInfo {
  final String header;
  final IconData icon;
  final List<GTFSRoute> Function() getRoutes;
  List<GTFSRoute> filteredRoutes = [];

  TabInfo(this.header, this.icon, this.getRoutes);
}

class LinesScreenState extends State<LinesScreen> with SingleTickerProviderStateMixin {
  static final tabs = [
    TabInfo('Трамваи', Icons.tram, () => GTFSService.trams),
    TabInfo('Тролеи', Icons.directions_bus_filled, () => GTFSService.trolleys),
    TabInfo('Автобуси', Icons.directions_bus, () => GTFSService.buses),
    TabInfo('Метро', Icons.subway, () => GTFSService.subway)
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
                      LastUpdatedText(),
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
