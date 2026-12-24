# TTimer

Temporizador (não visual).

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- No código, o componente `Timer1` chama-se `timer1`.

Palavras-chave: TTimer, Timer, temporizador, intervalo, Timer, repetir, relógio.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Interval | `interval` | número inteiro | 1000 | Milissegundos entre cada OnTimer (1000 = um segundo). |

Também tem as [propriedades comuns](comuns.md): Enabled.

## Eventos

No inspetor, separador Eventos: duplo clique no evento cria o procedimento no código (`void timer1Timer(TComponent sender)`).

| Evento | Em código | Quando acontece |
|---|---|---|
| OnTimer | `onTimer` | Acontece a cada Interval milissegundos, enquanto Enabled estiver ligado. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
void timer1Timer(TComponent sender) {
  labelHora.caption = timeToStr(now());   // Interval = 1000 → todos os segundos
}
```

