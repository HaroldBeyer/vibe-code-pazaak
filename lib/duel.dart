import 'dart:math';

const standard = [1, 2, 3, 4, 5, -1, -2, -3, -4, -5];

class Pilot {
  final List<int> hand;
  final field = <int>[];
  int wins = 0;
  bool stopped = false;
  Pilot(List<int> deck, Random rng)
      : hand = (deck.toList()..shuffle(rng)).take(4).toList();
  int get total => field.fold(0, (a, b) => a + b);
  void reset() {
    field.clear();
    stopped = false;
  }
}

class Duel {
  final Random rng;
  late final Pilot you, bot;
  int target = 0, round = 0;
  bool used = false, opening = true;
  String? result;
  bool get finished => you.wins == 3 || bot.wins == 3;
  Duel(List<int> deck, {Random? random}) : rng = random ?? Random() {
    you = Pilot(deck, rng);
    bot = Pilot(standard, rng);
    next();
  }
  int draw() => 1 + rng.nextInt(9);
  void next() {
    if (finished || (round > 0 && result == null)) return;
    round++;
    opening = true;
    target = 18 + rng.nextInt(5);
    result = null;
    used = false;
    for (final p in [you, bot]) {
      p.reset();
      p.field.add(draw());
    }
  }

  void play(int index) {
    if (used || result != null) return;
    you.field.add(you.hand.removeAt(index));
    used = true;
  }

  void respond() {
    if (bot.stopped) return;
    if (!opening) bot.field.add(draw());
    opening = false;
    final gap = target - bot.total;
    final options = bot.hand.where((c) => c <= gap);
    if (options.isNotEmpty) {
      final best = options.reduce(max);
      if (gap < 0 || best == gap || (best > 0 && gap - best <= 1)) {
        bot.field.add(best);
        bot.hand.remove(best);
      }
    }
    bot.stopped =
        bot.total >= target - 2 || (you.stopped && bot.total > you.total);
  }

  void commit(bool stop) {
    if (result != null) return;
    you.stopped = stop || you.total >= target;
    if (you.total <= target) {
      do {
        respond();
      } while (you.stopped && !bot.stopped);
    }
    if (you.total > target ||
        bot.total > target ||
        (you.stopped && bot.stopped)) {
      final diff = you.total > target
          ? -1
          : bot.total > target
              ? 1
              : you.total - bot.total;
      if (diff > 0) you.wins++;
      if (diff < 0) bot.wins++;
      result = diff == 0
          ? 'Empate'
          : diff > 0
              ? 'Você venceu'
              : 'K-07 venceu';
    } else {
      you.field.add(draw());
      used = false;
    }
  }
}
