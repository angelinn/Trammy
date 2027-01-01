import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LastUpdatedText extends StatefulWidget {
  const LastUpdatedText({super.key});

  @override
  State<LastUpdatedText> createState() => LastUpdatedTextState();
}

class LastUpdatedTextState extends State<LastUpdatedText> {
  DateTime? lastUpdated;

  @override
  void initState() {
    super.initState();
    initialize();
  }

  Future initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final settingsLastUpdated = prefs.getInt('settings_last_updated');

    if (settingsLastUpdated != null) {
      setState(() {
        lastUpdated = DateTime.fromMillisecondsSinceEpoch(settingsLastUpdated);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String lastUpdatedString = '';
    Color lastUpdatedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    if (lastUpdated != null) {
      lastUpdatedString = 
        '${lastUpdated!.day.toString().padLeft(2, '0')}.${lastUpdated!.month.toString().padLeft(2, '0')}.${lastUpdated!.year}  '
        '${lastUpdated!.hour.toString().padLeft(2, '0')}:${lastUpdated!.minute.toString().padLeft(2, '0')}';
    
      if (DateTime.now().difference(lastUpdated!) > const Duration(days: 1)) {
        lastUpdatedColor = Theme.of(context).colorScheme.error;
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 0, 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.info_outline,
            size: 16,
            color: lastUpdatedColor,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Обновено на $lastUpdatedString',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: lastUpdatedColor,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
