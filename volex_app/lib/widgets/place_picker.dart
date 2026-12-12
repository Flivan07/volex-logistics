import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/place.dart';

/// Bottom sheet with a searchable list of locations.
/// (Replace with Google Places autocomplete when a Maps key is available.)
Future<Place?> showPlacePicker(
  BuildContext context, {
  required String title,
  Place? exclude,
}) {
  return showModalBottomSheet<Place>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _PlacePickerSheet(title: title, exclude: exclude),
  );
}

class _PlacePickerSheet extends StatefulWidget {
  const _PlacePickerSheet({required this.title, this.exclude});

  final String title;
  final Place? exclude;

  @override
  State<_PlacePickerSheet> createState() => _PlacePickerSheetState();
}

class _PlacePickerSheetState extends State<_PlacePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final places = kPlaces.where((p) {
      if (widget.exclude != null && p == widget.exclude) return false;
      return q.isEmpty ||
          p.name.toLowerCase().contains(q) ||
          p.area.toLowerCase().contains(q);
    }).toList();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: VolexColors.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                autofocus: false,
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Search area or landmark',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: places.isEmpty
                  ? const Center(
                      child: Text(
                        'No matching locations',
                        style: TextStyle(color: VolexColors.mute),
                      ),
                    )
                  : ListView.separated(
                      itemCount: places.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final p = places[i];
                        return ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: VolexColors.accentSoft,
                            child: Icon(Icons.place_outlined,
                                color: VolexColors.accent),
                          ),
                          title: Text(p.name),
                          subtitle: Text(p.area),
                          onTap: () => Navigator.of(context).pop(p),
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
