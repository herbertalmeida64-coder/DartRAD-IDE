# TWindowTitle

O título da janela segue o Caption do formulário (unidade opcional: ffi).

Põe-se no formulário principal. Enquanto o formulário está aberto, o título da janela do Windows fica igual ao **Caption** dele: muda quando o código muda o Caption e quando a língua muda (com CaptionKey). Com **Title** preenchido, fica esse texto. Se abrir outro formulário que também tenha um TWindowTitle, manda esse até fechar. Na web muda o título do separador do navegador; no Android, o nome na lista de aplicações recentes; no macOS e no Linux não faz nada. No Windows procura a janela criada pelo `flutter create` (classe FLUTTER_RUNNER_WIN32_WINDOW); num projeto com um runner próprio, pode não a encontrar.

- Na paleta: página **System**.
- É não visual: no designer aparece como um ícone e na aplicação não se vê.
- Vive na unidade opcional **window** (`lib/rad/dartrad_window.dart`): ao gravar, o DartRAD acrescenta `ffi` ao pubspec.yaml só nos projetos que o usam.
- No código, o componente `WindowTitle1` chama-se `windowTitle1`.

Palavras-chave: TWindowTitle, WindowTitle, título da janela, barra de título, Windows, SetWindowText, separador do navegador, língua.

## Propriedades

| Propriedade | Em código | Tipo | Predefinido | Para que serve |
|---|---|---|---|---|
| Title | `title` | texto | '' | Título fixo para a janela. Vazio (o habitual) = o Caption do formulário onde o componente está, que muda com o código e com a língua. |

## Em código

Além das propriedades acima (com o nome em código), o componente tem:

- `className`: propriedade, `String`. O nome da classe (TButton…).
- `name`: propriedade, `String`. O nome dado no inspetor.
- `parent`: propriedade, `TComponent?`. O contentor onde está.
- `tag`: propriedade, `Object?`. Valor livre para guardares o que quiseres (como o Tag do Delphi).

## Exemplo

```dart
// Basta pôr o componente no formulário principal. O título acompanha o Caption:
void listView1Change(TComponent sender) {
  caption = 'Clientes (${listView1.items.length})';   // a janela passa a dizer o mesmo
}
```

