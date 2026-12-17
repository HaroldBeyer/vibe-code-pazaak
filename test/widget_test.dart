import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:void_deck/main.dart';
import 'package:void_deck/duel.dart';

void main() {
  test('100 duelos duram exatamente três rodadas', () {
    for (int i = 0; i < 100; i++) {
      final g = Duel(standard, random: Random(i));
      for (int j = 0; j < 500 && !g.finished; j++) {
        if (g.result != null) {
          g.next();
          continue;
        }
        if (g.phase != Phase.input) {
          g.advance();
          continue;
        }
        if (g.you.total > g.target && g.you.hand.isNotEmpty) g.play(0);
        g.commit(g.you.total >= g.target - 2);
      }
      expect(g.finished, isTrue);
      expect(g.round, 3);
      expect(g.scores.length, 3);
      expect(g.you.wins + g.bot.wins, lessThanOrEqualTo(3));
    }
  });
  test('mesa vazia, sorteio e trava com carta da mão', () {
    for (final heads in [true, false]) {
      final g = Duel(standard)..heads = heads;
      expect(g.you.field, isEmpty);
      expect(g.bot.field, isEmpty);
      g.advance();
      g.advance();
      expect(g.bot.field.isEmpty, heads);
      expect(g.you.field.isEmpty, !heads);
      if (!heads) g.advance();
      g.you.field
        ..clear()
        ..add(18);
      g.you.hand
        ..clear()
        ..add(2);
      g.play(0);
      expect(g.you.stopped, isTrue);
      expect(g.phase, Phase.robot);
      while (g.phase == Phase.robot) {
        g.advance();
      }
      expect(g.you.total, 20);
      expect(g.phase, Phase.done);
    }
  });
  test('o vencedor da última rodada pode perder o duelo', () {
    for (final tie in [false, true]) {
      final g = Duel(standard);
      for (final n in [20, tie ? 18 : 19, 17]) {
        g.phase = Phase.input;
        g.you.field.add(n);
        g.bot.field.add(18);
        g.bot.stopped = true;
        g.commit(true);
        g.next();
      }
      expect(g.finished, isTrue);
      expect(g.winner, tie ? null : g.you);
      expect(g.bot.wins, 1);
      expect(g.round, 3);
    }
  });
  testWidgets('edita, salva e joga', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(VoidDeck(prefs, audio: false));
    Future<void> tap(String s) async {
      await t.ensureVisible(find.text(s).first);
      await t.tap(find.text(s).first);
      await t.pumpAndSettle();
    }

    await tap('CONFIGURAÇÕES');
    await tap('NOX');
    expect(prefs.getInt('profile'), 4);
    await tap('Pulse');
    expect(prefs.getInt('track'), 1);
    await tap('Nebula');
    expect(prefs.getInt('track'), 2);
    await tap('Trilha sonora');
    expect(prefs.getBool('music'), false);
    await tap('LYRA');
    expect(prefs.getInt('profile'), 3);
    await tap('VOLTAR');
    await tap('EDITAR DECK');
    await tap('+1');
    await tap('+6');
    await tap('SALVAR DECK');
    expect(prefs.getStringList('deck')!.last, '6');
    await tap('INICIAR JOGO');
    await tap('DESAFIAR K-07');
    for (int i = 0; i < 7; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    await tap('PARAR');
    for (int i = 0; i < 14; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(find.text('PRÓXIMA RODADA'), findsOneWidget);
  });
}
