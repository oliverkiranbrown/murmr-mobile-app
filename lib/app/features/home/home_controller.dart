import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The different ways to view the homescreen.
enum ListViewFilter {
  day, 
  week, 
  month,
}

/// The currently active homescreen view.
/// 
/// Use [NotifierProvider] here because no fancy logic. 
final listViewFilter = NotifierProvider<ListViewFilterNotifier, ListViewFilter>(
  ListViewFilterNotifier.new,
);
class ListViewFilterNotifier extends Notifier<ListViewFilter> {
  @override
  ListViewFilter build() => ListViewFilter.day;
}