import 'package:sqflite/sqflite.dart';
import 'package:trammy/db/gtfs_db_builder.dart';
import 'package:trammy/db/gtfs_db_downloader.dart';
import 'package:trammy/models/gtfs/route.dart';
import 'package:trammy/models/gtfs/shape.dart';
import 'package:trammy/models/gtfs/stop.dart';
import 'package:trammy/models/gtfs/stop_time.dart';
import 'package:trammy/models/gtfs/trip.dart';
import 'package:trammy/services/gtfs_service.dart';

/// Repository for accessing GTFS data
class GTFSRepository {
  late GtfsDbDownloader dbBuilder;

  bool initialized = false;

  Future<void> initialize(String path) async {
    if (initialized) return;
    initialized = true;

    print('repository initialize');
    dbBuilder = GtfsDbDownloader(path);
    await dbBuilder.initialize();
  }

  Future<void> updateGTFS({
    required void Function(GTFSProgress progress) onProgress,
    required String workingDirectory,
    bool force = false
  }) async {
    await dbBuilder.updateGTFS(
      onProgress: onProgress,
      workingDirectory: workingDirectory,
      force: force
    );
  }

  /// Get all stops, optionally filtered by a search string
  Future<List<GTFSStop>> getStopsRaw(List<String> columns) async {
    final rows = await dbBuilder.db.query(
      'stops',
      columns: columns,
      where: 'stop_lat is NOT NULL AND stop_lon is NOT NULL',
      orderBy: 'stop_name ASC',
    );

    return rows.map((r) => GTFSStop.fromMap(r)).toList();
  }

  Future<List<GTFSStopRouteInfo>> getStops() async {
    final rows = await dbBuilder.db.query('stop_route_info', orderBy: 'stop_name ASC');
    return rows.map((r) => GTFSStopRouteInfo.fromMap(r)).toList();
  }

  Future<List<GTFSRoute>> getRoutes() async {
    final rows = await dbBuilder.db.query(
      'routes',
      where: 'EXISTS (SELECT 1 FROM trips WHERE trips.route_id = routes.route_id)',
      orderBy: 'route_short_name ASC',
    );
    
    return rows.map((r) => GTFSRoute.fromMap(r)).toList();
  }

  Future<List<GTFSTrip>> getTrips() async {
    final rows = await dbBuilder.db.query('trips');

    return rows.map((r) => GTFSTrip.fromMap(r)).toList();
  }

  Future<List<GTFSStopTimeData>> getStopTimesAfterNow(String stopCode, int limit) async {
    int normalizeHour(int hour, DateTime baseDay, DateTime dt) =>
        dt.day > baseDay.day ? hour + 24 : hour;

    final today = DateTime.now();
    final upperLimit = today.add(const Duration(hours: 2));

    final yyyymmdd =
    "${today.year.toString().padLeft(4,'0')}"
    "${today.month.toString().padLeft(2,'0')}"
    "${today.day.toString().padLeft(2,'0')}";
    final hh = normalizeHour(today.hour, today, today);
    final hhUpper = normalizeHour(upperLimit.hour, today, upperLimit);

    final hhmmssFixed = "${hh.toString().padLeft(2,'0')}:${today.minute.toString().padLeft(2,'0')}:${today.second.toString().padLeft(2,'0')}";
    final hhmmssUpperFixed = "${hhUpper.toString().padLeft(2,'0')}:${upperLimit.minute.toString().padLeft(2,'0')}:${upperLimit.second.toString().padLeft(2,'0')}";

final rows = await dbBuilder.db.rawQuery(
  '''
  SELECT
      st.trip_id,
      st.stop_id,
      st.arrival_time,
      st.departure_time,
      st.stop_sequence,
      t.route_id,
      t.trip_headsign,
      r.route_short_name,
      r.route_type,
      r.route_color
  FROM stop_times st
  JOIN stops s ON st.stop_id = s.stop_id
  JOIN trips t ON st.trip_id = t.trip_id
  JOIN routes r ON t.route_id = r.route_id
  JOIN calendar_dates cd ON t.service_id = cd.service_id
  WHERE s.stop_code = ?
    AND cd.date = ?
    AND cd.exception_type = 1
    AND st.departure_time >= ?
    AND st.departure_time <= ?
  ORDER BY st.arrival_time;
  ''',
  [stopCode, yyyymmdd, hhmmssFixed, hhmmssUpperFixed],);

    return rows.map((r) => GTFSStopTimeData.fromMap(r)).toList();
  }

  /// Get a single stop by its ID
  Future<GTFSStop?> getStopById(String id) async {
    final rows = await dbBuilder.db.query(
      'stops',
      where: 'stop_id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (rows.isEmpty) return null;
    return GTFSStop.fromMap(rows.first);
  }

  Future<List<GTFSShape>> getShapes(String shapeId) async {
    final rows = await dbBuilder.db.query('shapes', where: 'shape_id = ?', whereArgs: [shapeId]);
    return rows.map((r) => GTFSShape.fromMap(r)).toList();
  }
  Future<Map<String, List<String>>> getSortedStopIdsByTrip({
    required List<String> tripIds,
  }) async {
    if (tripIds.isEmpty) return {};

    final placeholders = List.filled(tripIds.length, '?').join(', ');
    final sql = '''
      SELECT trip_id, stop_id, stop_sequence
      FROM stop_times
      WHERE trip_id IN ($placeholders)
      ORDER BY trip_id, CAST(stop_sequence AS INTEGER) ASC
    ''';

    final rows = await dbBuilder.db.rawQuery(sql, tripIds);

    final byTrip = <String, List<String>>{};
    for (final row in rows) {
      final tripId = row['trip_id'] as String;
      final stopId = row['stop_id'] as String;
      byTrip.putIfAbsent(tripId, () => []).add(stopId);
    }
    return byTrip;
  }

  Future<List<GTFSStopTimeData>> getStopTimesForSingleStop({
  required List<String> tripIds,
  required String stopId,
  required DateTime date,
}) async {
  if (tripIds.isEmpty) return const [];

  final yyyymmdd = _formatGtfsDate(date);
  final placeholders = List.filled(tripIds.length, '?').join(', ');

  final sql = '''
    SELECT
      st.trip_id,
      st.arrival_time,
      st.departure_time,
      st.stop_sequence,
      st.stop_id
    FROM stop_times st
    INNER JOIN trips t ON t.trip_id = st.trip_id
    WHERE st.stop_id = ?
      AND st.trip_id IN ($placeholders)
      AND EXISTS (
        SELECT 1
        FROM calendar_dates cd
        WHERE cd.service_id = t.service_id
          AND cd.date = ?
          AND cd.exception_type = 1
      )
    ORDER BY st.departure_time ASC
  ''';

  final rows = await dbBuilder.db.rawQuery(
    sql,
    [stopId, ...tripIds, yyyymmdd],
  );

  return rows.map((r) => GTFSStopTimeData.fromMap(r)).toList();
}

  String _formatGtfsDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y$m$d';
  }
}
