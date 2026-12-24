// TListTile no gerador e na gravação: pelo caminho geral das propriedades e dos eventos.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _form(List<CompModel> tiles) {
  final f = newFormModel('Form1');
  for (final t in tiles) {
    f.children.add(t);
    t.parent = f;
  }
  return f;
}

void main() {
  test('só o que mudou: uma linha por propriedade, com os enums, os ícones e os eventos', () {
    final t = CompModel(type: 'TListTile', name: 'TileAviso')
      ..props.addAll({
        'Caption': 'Notificações',
        'Subtitle': 'Avisos dos estudos',
        'Icon': 'notifications',
        'Control': 'tcSwitch',
        'Checked': true,
        'ControlSide': 'csLeading',
        'ThreeLine': true,
      })
      ..events['OnChange'] = 'tileAvisoChange'
      ..events['OnClick'] = 'tileAvisoClick';
    final code = generateFormBase(_form([t]));
    for (final line in [
      '  late final TListTile tileAviso;',
      '    tileAviso = TListTile()',
      "      ..caption = 'Notificações'",
      "      ..subtitle = 'Avisos dos estudos'",
      '      ..icon = Icons.notifications',
      '      ..control = TTileControl.tcSwitch',
      '      ..checked = true',
      '      ..controlSide = TTileControlSide.csLeading',
      '      ..threeLine = true',
      '    tileAviso.onChange = tileAvisoChange;',
      '    tileAviso.onClick = tileAvisoClick;',
    ]) {
      expect(code, contains(line), reason: line);
    }
    // O que fica na omissão não se escreve.
    for (final p in ['trailingIcon', 'trailingText', 'groupName', 'dense', 'autoSize']) {
      expect(code, isNot(contains('..$p ')), reason: p);
    }
  });

  test('um TListTile com tudo na omissão gera só o nome e o Caption', () {
    final t = CompModel(type: 'TListTile', name: 'ListTile1')..props['Caption'] = 'ListTile1';
    final code = generateFormBase(_form([t]));
    final block = code.substring(code.indexOf('    listTile1 = TListTile()'), code.indexOf('    add(listTile1);'));
    expect(block.trim().split('\n').length, 3); // a criação, o name e o caption
  });

  test('gravar e reabrir: as propriedades ficam no .rform e voltam iguais', () {
    final t = CompModel(type: 'TListTile', name: 'RadPt')
      ..props.addAll({'Caption': 'Português', 'Control': 'tcRadio', 'GroupName': 'lingua', 'Checked': true});
    final f = _form([t]);
    final back = CompModel.fromJson(f.toJson());
    expect(back.children.single.props, t.props);
    expect(generateFormBase(back), generateFormBase(f));
  });
}
