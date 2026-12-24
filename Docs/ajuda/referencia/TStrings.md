# TStrings (listas de texto)

As listas de texto dos componentes (`listBox1.items`, `memo1.lines`, `comboBox1.items`, `radioGroup1.items`) são TStrings, como na VCL. Mudar a lista redesenha o componente.

Palavras-chave: TStrings, lista de texto, TStringList, Items, Lines, add.

## Membros

- `add(s)`: método, `int`. Acrescenta e devolve a posição.
- `assign(lista)`: método, `void`. Substitui todas as linhas pelas de outra lista.
- `beginUpdate()`: método, `void`. Junta várias mudanças num só redesenho (fecha com endUpdate).
- `clear()`: método, `void`. Apaga o conteúdo.
- `count`: propriedade, `int`. Número de linhas.
- `delete(indice)`: método, `void`. Apaga a linha dessa posição.
- `endUpdate()`: método, `void`.
- `indexOf(s)`: método, `int`. Posição do texto, ou -1.
- `insert(indice, s)`: método, `void`. Insere numa posição.
- `isEmpty`: propriedade, `bool`.
- `items`: propriedade, `List<String>`.
- `text`: propriedade, `String`. O texto (ler e mudar).

## Exemplo

```dart
listBox1.items.beginUpdate();
listBox1.items.clear();
for (final nome in ['Ana', 'Bruno', 'Carla']) {
  listBox1.items.add(nome);
}
listBox1.items.endUpdate();
final i = listBox1.items.indexOf('Bruno');   // 1
```

