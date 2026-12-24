# Rotinas globais

Funções do runtime (`lib/rad/dartrad.dart`) que se usam em qualquer formulário, como as da VCL (ShowMessage, IntToStr…). No editor, **Ctrl+Espaço** mostra-as.

Palavras-chave: showMessage, ShowMessage, mensagem, diálogo, confirmar, MessageDlg, InputBox, converter número, IntToStr, StrToInt, data, hora, Now.

| Rotina | Devolve | Para que serve |
|---|---|---|
| `showMessage(mensagem)` | `Future<void>` | Mostra uma mensagem com OK e espera que a fechem. |
| `showSnackBar(mensagem, {action, onAction})` | `void` | Mensagem curta em baixo, que desaparece sozinha (com um botão opcional, ex. Desfazer). |
| `confirmDlg(titulo, mensagem, {confirm, cancel, destructive})` | `Future<bool>` | Pergunta Sim/Não com título; `destructive: true` pinta o botão de vermelho. Devolve true se confirmar. |
| `messageDlg(mensagem)` | `Future<bool>` | Pergunta com OK/Cancelar; devolve true com OK. |
| `inputBox(titulo, pergunta, [valor])` | `Future<String>` | Pede um texto ao utilizador; devolve o texto (ou o valor inicial, se cancelar). |
| `pickDlg(titulo, itens, {label, selected, cancel, emptyText, search})` | `Future<T?>` | Pede uma escolha numa lista: um toque escolhe e fecha. Devolve o item, ou null se cancelar (botão, Esc ou tocar fora). `label` dá o texto de cada linha, `selected` fica com visto e `search` liga a pesquisa (por omissão, com mais de 12 itens). |
| `showLicenses({name, version, legalese})` | `Future<void>` | Abre a página de licenças da aplicação (Flutter, Dart, pacotes e o runtime do DartRAD); `name`, `version` e `legalese` são opcionais (o nome é o da aplicação). |
| `now()` | `DateTime` | A data e hora atuais. |
| `timeToStr(data)` | `String` | A hora como texto (HH:MM:SS). |
| `dateToStr(data)` | `String` | A data como texto (DD/MM/AAAA). |
| `formatDateTime(data, [padrao, lingua])` | `String` | A data segundo um padrão (o FormatDateTime do Delphi): `d`, `MM`, `MMM` (mês curto), `MMMM` (por extenso), `E`, `EEEE` (dia da semana), `y`, `yy`, `HH`, `mm`, `ss`; texto entre plicas sai tal e qual. Os nomes prontos são `TDateFormats.long` («8 de novembro de 2026»), `TDateFormats.weekday` («Quarta-feira, 9 de dezembro») e `TDateFormats.short` («8 NOV»); sem padrão, a data por extenso. A língua é a da aplicação (Application.locale: pt, en, es, fr; sem língua escolhida, português) ou a dada como `Locale('en')`. |
| `intToStr(i)` | `String` | Número inteiro para texto. |
| `strToInt(s)` | `int` | Texto para número inteiro (erro se não for número). |
| `strToIntDef(s, padrao)` | `int` | Texto para número inteiro, ou o valor padrão se não for número. |
| `floatToStr(x)` | `String` | Número decimal para texto. |
| `strToFloat(s)` | `double` | Texto para número decimal (aceita vírgula). |
| `strToFloatDef(s, padrao)` | `double` | Texto para número decimal, ou o valor padrão. |

## Exemplo

```dart
Future<void> btnApagarClick(TComponent sender) async {
  final idade = strToIntDef(editIdade.text, 0);
  if (idade < 18) {
    await showMessage('Só para maiores de idade.');
    return;
  }
  if (await confirmDlg('Apagar o registo?', 'Não dá para desfazer.', confirm: 'Apagar', destructive: true)) {
    showSnackBar('Apagado às ${timeToStr(now())}');
  }
}
```
