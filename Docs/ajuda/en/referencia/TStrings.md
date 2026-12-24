# TStrings (text lists)

The text lists of the components (`listBox1.items`, `memo1.lines`, `comboBox1.items`, `radioGroup1.items`) are TStrings, as in the VCL. Changing the list redraws the component.

Keywords: TStrings, text list, string list, TStringList, Items, Lines, add.

## Members

- `add(s)`: method, `int`. Appends and returns the position.
- `assign(lista)`: method, `void`. Replaces all the lines with those of another list.
- `beginUpdate()`: method, `void`. Groups several changes into a single redraw (close with endUpdate).
- `clear()`: method, `void`. Clears the content.
- `count`: property, `int`. Number of lines.
- `delete(indice)`: method, `void`. Deletes the line at that position.
- `endUpdate()`: method, `void`.
- `indexOf(s)`: method, `int`. Position of the text, or -1.
- `insert(indice, s)`: method, `void`. Inserts at a position.
- `isEmpty`: property, `bool`.
- `items`: property, `List<String>`.
- `text`: property, `String`. The text (read and change).

## Example

```dart
listBox1.items.beginUpdate();
listBox1.items.clear();
for (final nome in ['Ana', 'Bruno', 'Carla']) {
  listBox1.items.add(nome);
}
listBox1.items.endUpdate();
final i = listBox1.items.indexOf('Bruno');   // 1
```

