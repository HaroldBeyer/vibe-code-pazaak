import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:void_deck/main.dart';
import 'package:void_deck/duel.dart';

void main() {
  test('100 duelos terminam com três vitórias', () {
    for (int i = 0; i < 100; i++) {
      final g = Duel(standard, random: Random(i));
      for (int j = 0; j < 500 && !g.finished; j++) {
        if (g.result != null) {
          g.next();
          continue;
        }
        if (g.you.total > g.target && g.you.hand.isNotEmpty) g.play(0);
        g.commit(g.you.total >= g.target - 2);
      }
      expect(g.finished, isTrue);
      expect(g.you.wins + g.bot.wins, lessThan(6));
    }
  });
  testWidgets('edita, salva e joga', (t) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await t.pumpWidget(VoidDeck(prefs));
    Future<void> tap(String s) async {
      await t.ensureVisible(find.text(s).first);
      await t.tap(find.text(s).first);
      await t.pumpAndSettle();
    }

    await tap('EDITAR DECK');
    await tap('+1');
    await tap('+6');
    await tap('SALVAR DECK');
    expect(prefs.getStringList('deck')!.last, '6');
    await tap('INICIAR JOGO');
    await tap('DESAFIAR K-07');
    await tap('PARAR');
    expect(find.text('PRÓXIMA RODADA'), findsOneWidget);
  });
}
