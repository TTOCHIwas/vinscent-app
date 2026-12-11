// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'app_landscape_layout.dart';

class AppLandscapeEntry {
  const AppLandscapeEntry({
    required this.id,
    required this.title,
    required this.detail,
    this.leading,
  });
  final String id;
  final String title;
  final Widget detail;
  final Widget? leading;
}

class AppLandscapeListDetail extends StatefulWidget {
  const AppLandscapeListDetail({
    super.key,
    required this.entries,
    required this.fallback,
    this.header,
    this.footer,
    this.onRefresh,
    this.listBuilder,
  });
  final List<AppLandscapeEntry> entries;
  final Widget fallback;
  final Widget? header;
  final Widget? footer;
  final RefreshCallback? onRefresh;
  final Widget Function(String selectedId, ValueChanged<String> select)?
  listBuilder;

  @override
  State<AppLandscapeListDetail> createState() => _AppLandscapeListDetailState();
}

class _AppLandscapeListDetailState extends State<AppLandscapeListDetail> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) return widget.fallback;
    final selected =
        widget.entries.where((entry) => entry.id == _selectedId).firstOrNull ??
        widget.entries.first;
    void select(String id) => setState(() => _selectedId = id);
    final list =
        widget.listBuilder?.call(selected.id, select) ??
        ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            ?widget.header,
            for (final entry in widget.entries)
              ListTile(
                key: ValueKey('landscape-entry-${entry.id}'),
                selected: entry.id == selected.id,
                selectedColor: Theme.of(context).colorScheme.onSurface,
                selectedTileColor: Theme.of(context).colorScheme.onSurface
                    .withValues(alpha: .06),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: entry.leading,
                title: Text(
                  entry.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => select(entry.id),
              ),
            ?widget.footer,
          ],
        );
    return AppLandscapePanes(
      primaryFraction: .38,
      primary: Material(
        type: MaterialType.transparency,
        child: widget.onRefresh == null
            ? list
            : RefreshIndicator(onRefresh: widget.onRefresh!, child: list),
      ),
      secondary: Material(
        type: MaterialType.transparency,
        child: KeyedSubtree(key: ValueKey(selected.id), child: selected.detail),
      ),
      fallback: widget.fallback,
    );
  }
}
