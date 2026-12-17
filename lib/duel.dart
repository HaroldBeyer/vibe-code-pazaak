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

enum Phase { toss, deal, input, robot, done }

class Duel {
  final Random rng;
  late final Pilot you, bot;
  final int target = 20;
  int round = 0;
  late Phase phase;
  bool used = false, heads = true;
  String? result;
  static const rounds = 3;
  final scores = <(int, int)>[];
  bool get finished => scores.length == rounds;
  Pilot? get winner {
    if (!finished || you.wins == bot.wins) return null;
    return you.wins > bot.wins ? you : bot;
  }

  Duel(List<int> deck, {Random? random}) : rng = random ?? Random() {
    you = Pilot(deck, rng);
    bot = Pilot(standard, rng);
    next();
  }
  int draw() => 1 + rng.nextInt(9);
  void next() {
    if (finished || (round > 0 && result == null)) return;
    round++;
    heads = rng.nextBool();
    phase = Phase.toss;

    result = null;
    used = false;
    for (final p in [you, bot]) {
      p.reset();
    }
  }

  void play(int index) {
    if (used || phase != Phase.input) return;
    you.field.add(you.hand.removeAt(index));
    used = true;
    if (you.total >= target) commit(true);
  }

  void advance() {
    switch (phase) {
      case Phase.toss:
        phase = heads ? Phase.deal : Phase.robot;
      case Phase.deal:
        used = false;
        you.field.add(draw());
        phase = Phase.input;
        if (you.total == target ||
            (you.total > target &&
                !you.hand.any((n) => you.total + n <= target))) commit(true);
      case Phase.robot:
        _respond();
        _resolve(you.stopped ? Phase.robot : Phase.deal);
      case Phase.input:
      case Phase.done:
        return;
    }
  }

  void _respond() {
    if (bot.stopped) return;
    bot.field.add(draw());

    final gap = target - bot.total;
    final options = bot.hand.where((c) => c <= gap);
    if (options.isNotEmpty) {
      final best = options.reduce(max);
      if (gap < 0 || best == gap || (best > 0 && gap - best <= 1)) {
        bot.field.add(best);
        bot.hand.remove(best);
      }
    }
    bot.stopped = bot.total >= target ||
        (you.stopped ? bot.total > you.total : bot.total >= target - 2);
  }

  void commit(bool stop) {
    if (phase != Phase.input) return;
    you.stopped = stop || you.total >= target;
    _resolve(bot.stopped ? Phase.deal : Phase.robot);
  }

  void _resolve(Phase nextPhase) {
    phase = nextPhase;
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
      scores.add((you.total, bot.total));
      phase = Phase.done;
    }
  }
}
