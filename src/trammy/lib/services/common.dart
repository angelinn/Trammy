import 'dart:io';
import 'dart:ui';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:trammy/models/gtfs/stop.dart';
import 'package:trammy/services/gtfs_service.dart';

int? parseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String && value.trim().isNotEmpty) {
    return int.tryParse(value);
  }
  return null;
}

Color colorFromHex(String hexString) {
  final buffer = StringBuffer();
  if (hexString.length == 6 || hexString.length == 7)
    buffer.write('ff'); // add opacity if missing
  buffer.write(hexString.replaceFirst('#', ''));
  return Color(int.parse(buffer.toString(), radix: 16));
}

String transportTypeToString(TransportType transportType) {
  switch (transportType) {
    case TransportType.bus:
      return 'Автобус';
    case TransportType.tram:
      return 'Трамвай';
    case TransportType.trolley:
      return 'Тролей';
    case TransportType.subway:
      return 'Метро';
    default:
      return 'Неизвестен';
  }
}

Color transportTypeToColor(TransportType transportType) {
  if (!GTFSService.isDataLoaded.value) {
    return Colors.grey;
  }

  switch (transportType) {
    case TransportType.bus:
      return colorFromHex(GTFSService.buses.first.routeColor!);
    case TransportType.tram:
      return colorFromHex(GTFSService.trams.first.routeColor!);
    case TransportType.trolley:
      return colorFromHex(GTFSService.trolleys.first.routeColor!);
    case TransportType.subway:
      return colorFromHex(GTFSService.subway.first.routeColor!);
    default:
      return Colors.grey;
  }
}

IconData transportTypeToIcon(TransportType transportType) {
  switch (transportType) {
    case TransportType.bus:
      return Icons.directions_bus;
    case TransportType.tram:
      return Icons.tram;
    case TransportType.trolley:
      return Icons.directions_bus_filled;
    case TransportType.subway:
      return Icons.subway;
    default:
      return Icons.directions_bus;
  }
}

DateTime fromUnixTime(int unixTime) { 
  return DateTime.fromMillisecondsSinceEpoch(unixTime * 1000);
}

double bearingBetween(double lat1, double lon1, double lat2, double lon2) {
  double toRad(double d) => d * (pi / 180.0);
  double toDeg(double r) => r * (180.0 / pi);

  final dLon = toRad(lon2 - lon1);
  final aLat = toRad(lat1);
  final bLat = toRad(lat2);

  final y = sin(dLon) * cos(bLat);
  final x = cos(aLat) * sin(bLat) - sin(aLat) * cos(bLat) * cos(dLon);

  final brg = (toDeg(atan2(y, x)) + 360) % 360;

  return brg;
}


List<String> formatRouteName(String rawName) {
  final parts = rawName.split(' - ').map((p) => p.trim()).toList();

  String pairs = rawName;
  if (parts.length == 3 &&
      parts.first.toLowerCase() == parts.last.toLowerCase()) {
    
    pairs = '${parts[0]} – ${parts[1]}';
  }

  const keywords = {
    'ж.к.',
    'кв.',
    'ул.',
    'бул.',
    'пл.',
    'с.'
  };

  final splitPairs = pairs.split(RegExp(r'\s[–—−-]\s')).map((p) => p.trim()).toList();

  List<String> resultPairs = [];

  for (final pair in splitPairs) {
    List<String> filteredWords = [];
    final words = pair.split(' ').where((w) => w.isNotEmpty);
    for (final word in words) {
      bool found = false;
      for (final keyword in keywords) {
        if (word.toLowerCase().contains(keyword) && word.toLowerCase() != keyword) {
          final fixedWord = word.toLowerCase().split(keyword)[1];
          filteredWords.add(keyword.toLowerCase());

          if (fixedWord.isNotEmpty) {
            filteredWords.add("${fixedWord[0].toUpperCase()}${fixedWord.substring(1)}");
          }

          found = true;
          break;
        }
        else if (word.toLowerCase() == keyword) {
          filteredWords.add(word.toLowerCase());

          found = true;
          break;
        }
      }
      if (!found) {
        filteredWords.add("${word[0].toUpperCase()}${word.substring(1).toLowerCase()}");
      }
    }

    resultPairs.add(filteredWords.join(' '));
  }

  return resultPairs;
} 


class DebugLogger {
  static Future<void> append(String message) async {
    try {
      Directory generalDownloadDir = Directory('/storage/emulated/0/Download');
      final file = File('${generalDownloadDir.path}/trammy_debug.txt');
      final sink = file.openWrite(mode: FileMode.append);
      sink.writeln('${DateTime.now().toIso8601String()} $message');
      await sink.close();

      print('${DateTime.now().toIso8601String()} $message');
    } catch (_) {
      print('Failed to write debug log: $message');
    }
  }
}