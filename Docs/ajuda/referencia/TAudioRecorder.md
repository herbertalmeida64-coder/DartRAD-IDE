# TAudioRecorder

Gravador de áudio do microfone (unidade opcional: record).

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **recorder** (`lib/rad/dartrad_recorder.dart`): ao gravar, o DartRAD acrescenta `record` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `AudioRecorder1` chama-se `audioRecorder1`.

Palavras-chave: TAudioRecorder, AudioRecorder, gravar, microfone, gravação, record, voz.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| MaxSeconds | `maxSeconds` | número inteiro | 0 | A gravação pára sozinha ao fim destes segundos (0 = sem limite). |
| BitRate | `bitRate` | número inteiro | 64000 | Qualidade em bits por segundo: 64000 chega para voz; 128000 para música. |
| Mono | `mono` | True/False | True | Grava num só canal (voz): metade do tamanho. |

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void audioRecorder1Tick(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnTick | `onTick` | Acontece cerca de 4 vezes por segundo durante a gravação: mostra elapsed e level. |
| OnStateChange | `onStateChange` | Acontece quando a gravação começa, pausa, retoma ou pára (vê state). |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

