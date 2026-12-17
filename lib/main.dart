import 'soundtrack.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'duel.dart';

const red = Color(0xffff493e),
    ice = Color(0xff78dafa),
    steel = Color(0xffabb2be);
const gap = SizedBox(height: 18);
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(VoidDeck(await SharedPreferences.getInstance()));
}

class VoidDeck extends StatelessWidget {
  final SharedPreferences prefs;
  final bool audio;
  const VoidDeck(this.prefs, {super.key, this.audio = true});
  @override
  Widget build(BuildContext context) => MaterialApp(
      title: 'Void Deck',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true)
          .copyWith(colorScheme: const ColorScheme.dark(primary: red)),
      home: Console(prefs, audio));
}

class Console extends StatefulWidget {
  final SharedPreferences prefs;
  final bool audio;
  const Console(this.prefs, this.audio, {super.key});
  @override
  State<Console> createState() => _ConsoleState();
}

enum PageId { home, edit, rival, table, settings }

class _ConsoleState extends State<Console> {
  late List<int> deck =
      widget.prefs.getStringList('deck')?.map(int.parse).toList() ??
          standard.toList();
  List<int> draft = [];
  late Duel game;
  PageId page = PageId.home;
  late final sound = Soundtrack(widget.prefs, widget.audio);
  @override
  void dispose() {
    sound.dispose();
    super.dispose();
  }

  void go(PageId p) {
    sound.champion = null;
    sound.cue(p == PageId.table ? 'coin' : 'tap');
    setState(() => page = p);
  }

  void feedbackForTurn() {
    if (game.phase == Phase.toss) {
      sound.cue('coin');
      return;
    }
    if (game.finished && game.winner != null) {
      sound.champion = game.winner == game.you ? profile : 5;
      sound.sync();
      return;
    }
    if (game.phase == Phase.done) {
      sound.cue(switch (game.result) {
        'Empate' => 'tie',
        'Você venceu' => 'win',
        _ => 'loss'
      });
    } else if (game.you.total == 20 && game.you.stopped) {
      sound.cue('lock');
    }
  }

  Widget audioSetting(String title, String key, bool value) => SwitchListTile(
      title: Text(title),
      value: value,
      onChanged: (v) {
        widget.prefs.setBool(key, v);
        setState(() {});
        sound.cue('tap');
      });
  void start() {
    game = Duel(deck);
    go(PageId.table);
    runTurns();
  }

  late int profile = widget.prefs.getInt('profile') ?? 0;
  static const names = ['NARA', 'VEX', 'RAI', 'LYRA', 'NOX', 'K-07'];
  Future<void> runTurns() async {
    final duel = game;
    while (duel.phase != Phase.input && duel.phase != Phase.done) {
      await Future<void>.delayed(Duration(
          milliseconds: switch (duel.phase) {
        Phase.toss => 2900,
        Phase.robot => 850,
        _ => 420
      }));
      if (!mounted || page != PageId.table || duel != game) return;
      final before = duel.phase;
      setState(duel.advance);
      if (before != Phase.toss) sound.cue('deal');
      if (duel.phase == Phase.done ||
          (before == Phase.deal && duel.you.total == 20) ||
          (before == Phase.robot && duel.bot.total == 20)) {
        if (duel.phase == Phase.done) {
          feedbackForTurn();
        } else {
          sound.cue('lock');
        }
      }
    }
  }

  void move(void Function() fn) {
    setState(fn);
    feedbackForTurn();
    runTurns();
  }

  Widget avatar(int i, double size) => Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: i == 5 ? red : ice, width: 2)),
      child: i == 4
          ? Image.asset('assets/nox.jpg', fit: BoxFit.cover)
          : OverflowBox(
              minWidth: size * 3,
              maxWidth: size * 3,
              minHeight: size * 2,
              maxHeight: size * 2,
              alignment: Alignment((i % 3) - 1.0, i < 3 ? -1 : 1),
              child: Image.asset('assets/crew.jpg', fit: BoxFit.fill)));
  List<Widget> settings() => [
        label('CONFIGURAÇÕES', 22, Colors.white),
        gap,
        label('ESCOLHA SEU PERSONAGEM'),
        gap,
        Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 12,
            children: [
              for (int i = 0; i < 5; i++)
                TextButton(
                    onPressed: () {
                      sound.cue('profile');
                      setState(() => profile = i);
                      widget.prefs.setInt('profile', i);
                    },
                    style: TextButton.styleFrom(
                        backgroundColor: i == profile
                            ? red.withOpacity(.22)
                            : Colors.white10),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      avatar(i, 84),
                      const SizedBox(height: 8),
                      label(names[i], 12, i == profile ? red : Colors.white)
                    ]))
            ]),
        gap,
        label('PERFIL ATIVO  /  ${names[profile]}'),
        audioSetting('Trilha sonora', 'music', sound.music),
        Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
          for (int i = 0; i < Soundtrack.tracks.length; i++)
            ChoiceChip(
                label: Text(Soundtrack.tracks[i]),
                selected: sound.track == i,
                onSelected: (_) {
                  widget.prefs.setInt('track', i);
                  setState(() {});
                  sound.cue('tap');
                })
        ]),
        audioSetting('Efeitos sonoros', 'effects', sound.effects),
        action('VOLTAR', Icons.check, () => go(PageId.home), hot: true)
      ];
  Widget coin() => TweenAnimationBuilder<double>(
      key: ValueKey(game.round),
      duration: const Duration(milliseconds: 1850),
      tween: Tween(begin: 0, end: 1),
      builder: (context, t, _) {
        final angle = (game.heads ? 8 : 9) * pi * Curves.easeOut.transform(t);
        final face = cos(angle) >= 0;
        final c = face ? ice : red;
        return Column(children: [
          label('CARA  /  VOCÊ      •      COROA  /  K-07', 11),
          SizedBox(
              height: 144,
              child: Center(
                  child: Transform.translate(
                      offset: Offset(0, 20 - 46 * sin(pi * t)),
                      child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.identity()
                            ..setEntry(3, 2, .002)
                            ..rotateX(angle)
                            ..rotateX(face ? 0 : pi),
                          child: Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: c, width: 4),
                                  gradient: LinearGradient(
                                      colors: [Colors.white, c, Colors.black],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight),
                                  boxShadow: [
                                    BoxShadow(
                                        color: c.withOpacity(.4),
                                        blurRadius: 18)
                                  ]),
                              child: Icon(face ? Icons.person : Icons.smart_toy,
                                  size: 50, color: Colors.black)))))),
          label(
              t < 1
                  ? 'SORTEANDO…'
                  : game.heads
                      ? 'CARA • VOCÊ COMEÇA'
                      : 'COROA • K-07 COMEÇA',
              15,
              c)
        ]);
      });

  Widget label(String s, [double size = 12, Color color = steel]) => Text(s,
      textAlign: TextAlign.center,
      style: TextStyle(
          fontSize: size,
          color: color,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.6));
  Widget action(String s, IconData icon, VoidCallback? tap,
          {bool hot = false}) =>
      Padding(
          padding: const EdgeInsets.only(top: 10),
          child: FilledButton.icon(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 54),
                  backgroundColor: hot ? red : const Color(0xff1a1e26),
                  foregroundColor: hot ? Colors.black : Colors.white,
                  shape: const BeveledRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(9))),
                  side: BorderSide(color: hot ? red : Colors.white24)),
              onPressed: tap,
              icon: Icon(icon),
              label: Text(s,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, letterSpacing: 1.3))));
  Widget card(int n, [VoidCallback? tap, double w = 49, bool signed = true]) {
    final c = !signed
        ? steel
        : n < 0
            ? red
            : ice;
    return Material(
        color: Colors.transparent,
        child: InkWell(
            onTap: tap,
            child: Ink(
                width: w,
                height: w * 1.36,
                decoration: BoxDecoration(
                    border: Border.all(color: c.withOpacity(.8)),
                    borderRadius: BorderRadius.circular(5),
                    gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.alphaBlend(
                              c.withOpacity(.26), const Color(0xff14161a)),
                          const Color(0xff0a0c11)
                        ])),
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Container(height: 2, width: w * .38, color: c),
                      Text('${signed && n > 0 ? "+" : ""}$n',
                          style: TextStyle(
                              fontSize: w * .42,
                              color: c,
                              fontWeight: FontWeight.w900)),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (int i = 0; i < 5; i++)
                              Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 1),
                                  width: 2,
                                  height: 4,
                                  color: c.withOpacity(.6))
                          ])
                    ]))));
  }

  Widget strip(List<Widget> cards) => Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: cards);
  Widget panel(List<Widget> body) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xea101319),
          border: Border.all(color: Colors.white24),
          borderRadius: BorderRadius.circular(8)),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: body));
  List<Widget> home() => [
        label('ESTAÇÃO  07    /    ÓRBITA EXTERNA', 11, red),
        SizedBox(
            height: 215,
            child: Stack(alignment: Alignment.center, children: [
              Positioned.fill(child: CustomPaint(painter: Reactor())),
              for (int i = -1; i <= 1; i++)
                Transform.translate(
                    offset: Offset(i * 55.0, i == 0 ? 0 : 15),
                    child: Transform.rotate(
                        angle: i * .26,
                        child: card([-4, 6, 3][i + 1], null, 78)))
            ])),
        const FittedBox(
            child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: 'VOID '),
                  TextSpan(text: 'DECK', style: TextStyle(color: red))
                ]),
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    letterSpacing: 4,
                    fontSize: 76))),
        label('D U E L O   D E   C A R T A S', 11),
        gap,
        action('INICIAR JOGO', Icons.play_arrow_rounded, () => go(PageId.rival),
            hot: true),
        action('EDITAR DECK', Icons.style_outlined, () {
          draft = deck.toList();
          go(PageId.edit);
        }),
        gap,
        action('CONFIGURAÇÕES', Icons.settings, () => go(PageId.settings)),
        TextButton(onPressed: rules, child: label('COMO JOGAR'))
      ];
  void rules() {
    sound.cue('tap');
    showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
                title: const Text('Como jogar'),
                content: const Text(
                    'A partida dura três rodadas. Quem vencer mais rodadas ganha. Se o placar ficar igual, a partida termina empatada. A moeda decide quem começa cada rodada. Ao atingir 20, você para automaticamente. Chegue mais perto sem passar. Empate não dá ponto.\n\nCada turno começa com uma carta de 1 a 9. Toque em até uma carta da mão para ajustar o total. Se passar, use uma negativa antes de confirmar.\n\nEncerrar turno passa a vez. Parar fixa seu total e deixa o rival terminar. As quatro cartas da mão duram a partida inteira.'),
                actions: [
                  TextButton(
                      onPressed: () {
                        sound.cue('tap');
                        Navigator.pop(ctx);
                      },
                      child: const Text('Entendi'))
                ]));
  }

  List<Widget> edit() => [
        label('EDITAR DECK', 25, Colors.white),
        gap,
        panel([
          label('SEU DECK   /   ${draft.length} DE 10', 13, red),
          gap,
          strip([
            for (int i = 0; i < draft.length; i++)
              card(draft[i], () {
                sound.cue('remove');
                setState(() => draft.removeAt(i));
              }, 44)
          ]),
          gap,
          const Text('Toque para remover', textAlign: TextAlign.center)
        ]),
        gap,
        label('ARSENAL   /   TOQUE PARA ADICIONAR'),
        gap,
        for (final sign in [1, -1])
          Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: strip([
                for (int i = 1; i <= 6; i++)
                  card(
                      i * sign,
                      draft.length == 10
                          ? null
                          : () {
                              sound.cue('play');
                              setState(() => draft.add(i * sign));
                            },
                      40)
              ])),
        TextButton(
            onPressed: () {
              sound.cue('remove');
              setState(() => draft.clear());
            },
            child: const Text('Limpar deck')),
        action(
            'SALVAR DECK',
            Icons.save_outlined,
            draft.length != 10
                ? null
                : () async {
                    sound.cue('save');
                    final copy = draft.toList();
                    await widget.prefs.setStringList(
                        'deck', copy.map((e) => e.toString()).toList());
                    if (mounted) {
                      deck = copy;
                      go(PageId.home);
                    }
                  },
            hot: true)
      ];
  List<Widget> rival() => [
        label('ESCOLHA O ADVERSÁRIO', 19, Colors.white),
        gap,
        panel([
          SizedBox(
              height: 190,
              child: CustomPaint(
                  painter: Reactor(), child: Center(child: avatar(5, 126)))),
          label('K-07', 32, Colors.white),
          label('DROIDE SENTINELA  /  PADRÃO', 12, red),
          gap,
          const Text(
              'Usa cartas numéricas e costuma parar a dois pontos da meta.',
              textAlign: TextAlign.center),
          gap,
          action('DESAFIAR K-07', Icons.bolt, start, hot: true)
        ])
      ];
  Widget side(Pilot p, String name) => panel([
        Row(children: [
          avatar(p == game.bot ? 5 : profile, 42),
          const SizedBox(width: 8),
          Flexible(child: label(name, 12, Colors.white)),
          const SizedBox(width: 8),
          for (int i = 0; i < 3; i++)
            Icon(Icons.diamond,
                size: 14, color: p.wins > i ? red : Colors.white24),
          const Spacer(),
          if (p.stopped) label('PAROU', 10),
          const SizedBox(width: 6),
          label('${p.total}', 24, p.total > game.target ? red : ice)
        ]),
        const SizedBox(height: 8),
        strip([for (final n in p.field) card(n, null, 34, false)])
      ]);
  Widget scoreboard() =>
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        label(names[profile], 14, ice),
        const SizedBox(width: 16),
        label('${game.you.wins}  ×  ${game.bot.wins}', 26, Colors.white),
        const SizedBox(width: 16),
        label('K-07', 14, red)
      ]);
  List<Widget> finale() {
    final winner = game.winner;
    final id = winner == game.you ? profile : 5;
    return [
      label('FIM DA PARTIDA', 13, steel),
      const SizedBox(height: 8),
      label(winner == null ? 'EMPATE' : '${names[id]} VENCEU!', 26,
          winner == game.bot ? red : ice),
      if (winner != null)
        VictoryDance(id)
      else
        Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [avatar(profile, 80), avatar(5, 80)]),
      scoreboard(),
      gap,
      panel([
        for (final (i, score) in game.scores.indexed)
          Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    label('${score.$1}', 17, score.$1 > 20 ? red : ice),
                    label('RODADA ${i + 1}'),
                    label('${score.$2}', 17, score.$2 > 20 ? red : Colors.white)
                  ]))
      ]),
      action('REVANCHE', Icons.refresh, start, hot: true),
      action('MENU INICIAL', Icons.home_outlined, () => go(PageId.home))
    ];
  }

  List<Widget> table() {
    final g = game, p = g.you;
    if (g.finished) return finale();
    final over = p.total > g.target;
    return [
      label('RODADA ${g.round} DE 3   /   META ${g.target}', 15, steel),
      const SizedBox(height: 6),
      scoreboard(),
      gap,
      side(g.bot, 'K-07'),
      const SizedBox(height: 10),
      side(p, names[profile]),
      gap,
      if (g.phase == Phase.toss)
        coin()
      else if (g.phase == Phase.robot || g.phase == Phase.deal)
        label(g.phase == Phase.robot ? 'VEZ DE K-07' : 'SUA VEZ', 14, ice)
      else if (g.result != null) ...[
        label('FIM DA RODADA'),
        label(g.result!, 26, Colors.white),
        gap,
        action('PRÓXIMA RODADA', Icons.arrow_forward, () => move(g.next),
            hot: true)
      ] else ...[
        label(
            over
                ? 'LIMITE EXCEDIDO'
                : g.used
                    ? 'CARTA UTILIZADA'
                    : 'SUA MÃO   /   ${p.hand.length} RESTANTES',
            12,
            over ? red : steel),
        gap,
        Opacity(
            opacity: g.used ? 0.45 : 1,
            child: strip([
              for (int i = 0; i < p.hand.length; i++)
                card(
                    p.hand[i],
                    g.used
                        ? null
                        : () {
                            sound.cue('play');
                            move(() => g.play(i));
                          },
                    56)
            ])),
        gap,
        if (p.total < g.target)
          action('ENCERRAR TURNO', Icons.arrow_forward, () {
            sound.cue('turn');
            move(() => g.commit(false));
          }, hot: true),
        action(over ? 'CEDER RODADA' : 'PARAR', Icons.pan_tool_outlined, () {
          sound.cue('hold');
          move(() => g.commit(true));
        }, hot: p.total >= g.target)
      ]
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: const Color(0xff07090e),
      body: Container(
          decoration: const BoxDecoration(
              gradient: RadialGradient(
                  center: Alignment(0, -.55),
                  radius: .85,
                  colors: [Color(0xff38141a), Color(0xff090b10)])),
          child: SafeArea(
              child: Column(children: [
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(children: [
                  if (page != PageId.home)
                    IconButton(
                        tooltip: 'Menu',
                        onPressed: () => go(PageId.home),
                        icon: const Icon(Icons.arrow_back))
                  else
                    const SizedBox(
                        height: 56,
                        child: Icon(Icons.hexagon_outlined, color: red)),
                  label('  VD   //   01'),
                  const Spacer(),
                  IconButton(
                      onPressed: rules, icon: const Icon(Icons.help_outline))
                ])),
            const Divider(height: 1, color: Colors.white12),
            Expanded(
                child: LayoutBuilder(
                    builder: (context, b) => SingleChildScrollView(
                        child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: b.maxHeight),
                            child: Center(
                                child: Container(
                                    width: 440,
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: switch (page) {
                                          PageId.home => home(),
                                          PageId.settings => settings(),
                                          PageId.edit => edit(),
                                          PageId.rival => rival(),
                                          PageId.table => table()
                                        })))))))
          ]))));
}

class Reactor extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final r = min(size.width, size.height) * .46;
    final p = Paint()..style = PaintingStyle.stroke;
    for (int i = 0; i < 120; i++) {
      canvas.rotate(pi / 60);
      canvas.drawLine(
          Offset(r, 0),
          Offset(r + (i % 5 == 0 ? 7 : 3), 0),
          p
            ..color = i % 5 == 0 ? red : Colors.white24
            ..strokeWidth = 1);
      if (i % 20 == 0) {
        for (final (scale, width, color) in [
          (.94, 3.0, red),
          (.84, 10.0, Colors.white12),
          (.72, 1.0, Colors.white38)
        ]) {
          canvas.drawArc(
              Rect.fromCircle(center: Offset.zero, radius: r * scale),
              .06,
              .92,
              false,
              p
                ..color = color
                ..strokeWidth = width);
        }
      }
    }
  }

  @override
  bool shouldRepaint(Reactor oldDelegate) => false;
}

class VictoryDance extends StatelessWidget {
  final int pilot;
  const VictoryDance(this.pilot, {super.key});

  @override
  Widget build(BuildContext context) => Center(
      child: TweenAnimationBuilder<double>(
          duration: const Duration(seconds: 5),
          tween: Tween(begin: 0, end: 20),
          child: Image.asset('assets/dance.jpg', fit: BoxFit.fill),
          builder: (context, t, sheet) {
            final frame = t.floor() % 4;
            const size = 172.0;
            return ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: SizedBox.square(
                    dimension: size,
                    child: OverflowBox(
                        minWidth: size * 4,
                        maxWidth: size * 4,
                        minHeight: size * 6,
                        maxHeight: size * 6,
                        alignment:
                            Alignment(frame * 2 / 3 - 1, pilot * 2 / 5 - 1),
                        child: sheet)));
          }));
}
