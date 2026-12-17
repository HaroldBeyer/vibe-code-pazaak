# Void Deck

[Jogar no navegador](https://haroldbeyer.github.io/vibe-code-pazaak/)

Duelo orbital para um jogador, feito em Flutter para Web e Android.

## Jogar

Escolha Orbit, Pulse ou Nebula em Configurações. A música começa na primeira interação e a vitória tem uma melodia própria para cada personagem. Música e efeitos podem ser desligados separadamente. Escolha um dos cinco retratos em Configurações. O perfil fica salvo no dispositivo. Monte um deck de dez cartas de +1 a +6 e −1 a −6. Vale repetir. Quatro delas formam sua mão para a partida inteira. O deck fica salvo no dispositivo.

Desafie K-07 em três rodadas. Quem vencer mais rodadas ganha. Placares iguais terminam em empate. A mesa começa vazia e a moeda decide a primeira jogada de cada rodada. Cara favorece você e coroa favorece o droide. Ao atingir 20, o jogador para automaticamente. Cada turno traz uma carta de 1 a 9. Use até uma carta da mão antes de passar a vez ou parar. Se passar da meta, uma carta negativa pode salvar a rodada. Empates não dão pontos.

## Desenvolvimento

Com Flutter e Dart 3.4.3 ou superior, execute na raiz do projeto

    flutter pub get
    flutter run -d chrome

Para Android, selecione um dispositivo com flutter devices e use flutter run -d ID.

    flutter analyze
    flutter test
    flutter build web

