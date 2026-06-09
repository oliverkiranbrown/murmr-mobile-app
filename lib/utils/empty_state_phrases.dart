import 'package:murmr_mobile_app/utils/time_view.dart';

/// Phrases shown on the home feed when no events exist for a given period.
///
/// Keyed by `(TimeView, isPast)` — `isPast = true` for periods already gone,
/// `isPast = false` for the current or future period. Phrases within each list
/// are displayed in random order, cycling every few seconds.
const Map<(TimeView, bool), List<String>> emptyStatePhrases = {
  (TimeView.day, false): [
    "No events today. Why not make some plans?",
    "Nothing on tonight — good excuse to call an old mate.",
    "All clear today. What if you were the one to make something happen?",
    "No plans today. Sometimes the best ones are made last minute.",
    "Nothing lined up. Take some time for yourself ♥",
    "A quiet one today. Might be just what you needed.",
  ],
  (TimeView.day, true): [
    "Nothing on that day. Hope it was a good one.",
    "A quiet day. Sometimes those are the best kind.",
    "No events that day — sounds like a bit of breathing room.",
  ],
  (TimeView.week, false): [
    "Nothing lined up this week. A good time to reach out.",
    "A quiet week ahead. Who haven't you caught up with lately?",
    "No plans yet this week. Why not be the one to make something happen?",
    "Nothing this week. The best hangs are the ones you haven't planned yet.",
  ],
  (TimeView.week, true): [
    "A quiet week. Hope it was a good one.",
    "Nothing on that week — sometimes you just need the space.",
    "A restful week by the looks of it. Hope you recharged.",
  ],
  (TimeView.month, false): [
    "Nothing planned this month. A fresh slate — fill it how you like.",
    "No events this month. Plenty of time to change that.",
    "A quiet month ahead. Who do you want to spend it with?",
    "Nothing yet this month. The people you're thinking of are probably free too.",
  ],
  (TimeView.month, true): [
    "A quiet month. Hope it was a good one.",
    "Nothing on that month — even the best of us need a quieter season.",
    "Not much that month. Hope you found your own kind of fun.",
  ],
};
