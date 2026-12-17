# Void Deck

Duelo orbital para um jogador, feito em Flutter para Web e Android.

## Jogar

Monte um deck de dez cartas de +1 a +6 e −1 a −6. Vale repetir. Quatro delas formam sua mão para a partida inteira. O deck fica salvo no dispositivo.

Desafie K-07 e vença três rodadas. A cada rodada a meta muda entre 18 e 22. Cada turno traz uma carta de 1 a 9. Use até uma carta da mão antes de comprar de novo ou parar. Se passar da meta, uma carta negativa pode salvar a rodada. Empates não dão pontos.

## Desenvolvimento

Com Flutter e Dart 3.4.3 ou superior, execute na raiz do projeto

    flutter pub get
    flutter run -d chrome

Para Android, selecione um dispositivo com flutter devices e use flutter run -d ID.

    flutter analyze
    flutter test
    flutter build web
