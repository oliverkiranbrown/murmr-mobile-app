import 'package:murmr_mobile_app/shared/time_view.dart';

/// Warm invitation phrases shown on the home feed when no events exist.
///
/// Keyed by `(TimeView, isPast)` — `isPast = true` for periods already gone,
/// `isPast = false` for the current or future period.
const Map<(TimeView, bool), List<String>> invitationPhrases = {
  (TimeView.day, false): [
    'No events today. Why not make some plans?',
    'Nothing on tonight — good excuse to call an old mate.',
    'All clear today. What if you were the one to make something happen?',
    'No plans today. Sometimes the best ones are made last minute.',
    'Nothing lined up. Take some time for yourself ♥',
    'A quiet one today. Might be just what you needed.',
  ],
  (TimeView.day, true): [
    'Nothing on that day. Hope it was a good one.',
    'A quiet day. Sometimes those are the best kind.',
    'No events that day — sounds like a bit of breathing room.',
  ],
  (TimeView.week, false): [
    'Nothing lined up this week. A good time to reach out.',
    "A quiet week ahead. Who haven't you caught up with lately?",
    'No plans yet this week. Why not be the one to make something happen?',
    "Nothing this week. The best hangs are the ones you haven't planned yet.",
  ],
  (TimeView.week, true): [
    'A quiet week. Hope it was a good one.',
    'Nothing on that week — sometimes you just need the space.',
    'A restful week by the looks of it. Hope you recharged.',
  ],
  (TimeView.month, false): [
    'Nothing planned this month. A fresh slate — fill it how you like.',
    'No events this month. Plenty of time to change that.',
    'A quiet month ahead. Who do you want to spend it with?',
    "Nothing yet this month. The people you're thinking of are probably free too.",
  ],
  (TimeView.month, true): [
    'A quiet month. Hope it was a good one.',
    'Nothing on that month — even the best of us need a quieter season.',
    'Not much that month. Hope you found your own kind of fun.',
  ],
};

// ---------------------------------------------------------------------------
// Quotes
// ---------------------------------------------------------------------------

/// A quote paired with its author attribution.
typedef Quote = ({String text, String author});

/// Quotes about friendship and community shown as an alternative empty state.
///
/// Displayed verbatim — do not modify or invent quotes.
const List<Quote> communityQuotes = [
  (
    text:
        'A community is like a ship; everyone ought to be prepared to take the helm.',
    author: 'Henrik Ibsen',
  ),
  (
    text:
        'Never doubt that a small group of thoughtful, committed citizens can change the world; indeed, it\'s the only thing that ever has.',
    author: 'Margaret Mead',
  ),
  (
    text:
        'Building community for its own sake is like attending a cancer support group without having cancer.',
    author: 'Alan Hirsch',
  ),
  (
    text:
        'No man is an island, entire of itself; every man is a piece of the continent.',
    author: 'John Donne',
  ),
  (
    text:
        'Building community is to the collective as spiritual practice is to the individual.',
    author: 'Grace Lee Boggs',
  ),
  (
    text: 'Remember, George: no man is a failure who has friends.',
    author: 'Clarence, It\'s a Wonderful Life (1946)',
  ),
  (
    text:
        'The truth is, everyone is going to hurt you. You just got to find the ones worth suffering for.',
    author: 'Bob Marley',
  ),
  (
    text:
        'There is nothing better than a friend, unless it is a friend with chocolate.',
    author: 'Linda Grayson',
  ),
  (
    text:
        'Each friend represents a world in us, a world possibly not born until they arrive, and it is only by this meeting that a new world is born.',
    author: 'Anaïs Nin',
  ),
  (
    text:
        'Friendship is the hardest thing in the world to explain. It\'s not something you learn in school. But if you haven\'t learned the meaning of friendship, you really haven\'t learned anything.',
    author: 'Muhammad Ali',
  ),
  (
    text:
        'It is more fun to talk with someone who doesn\'t use long, difficult words but rather short, easy words like \'What about lunch?\'',
    author: 'A. A. Milne, Winnie-the-Pooh',
  ),
  (
    text:
        'He experienced the singular pleasure of watching people he loved fall in love with other people he loved.',
    author: 'Hanya Yanagihara, A Little Life',
  ),
  (
    text:
        'Friendship is everything. Friendship is more than talent. It is more than the government. It is almost the equal of family.',
    author: 'Mario Puzo, The Godfather',
  ),
  (
    text: 'A friend may be waiting behind a stranger\'s face.',
    author: 'Maya Angelou, Letter to My Daughter',
  ),
  (
    text:
        'There is no happiness like that of being loved by your fellow creatures, and feeling that your presence is an addition to their comfort.',
    author: 'Charlotte Brontë, Jane Eyre',
  ),
  (
    text: 'Time doesn\'t take away from friendship, nor does separation.',
    author: 'Tennessee Williams',
  ),
  (
    text:
        'Tis the privilege of friendship to talk nonsense, and to have her nonsense respected.',
    author: 'Charles Lamb',
  ),
  (
    text: 'Friendship is a wildly underrated medication.',
    author: 'Anna Deavere Smith',
  ),
  (
    text: 'It is no longer enough to automate information flows about us; the goal now is to automate us.',
    author: 'Shoshana Zuboff, The Age of Surveillance Capitalism',
  ),
  (
    text: 'Surveillance capitalism unilaterally claims human experience as free raw material for translation into behavioral data.',
    author: 'Shoshana Zuboff',
  )
];
