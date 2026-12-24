// TListTile: uma linha de lista do Material 3 (ListTile, CheckboxListTile, SwitchListTile e
// RadioListTile do Flutter), com as medidas do Flutter e a densidade da plataforma.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Põe [tile] num TFlowPanel e, por baixo, o widget do Flutter [reference] com o tema sem
/// densidade nem área de toque dadas (em teste, as de Android), como numa app Flutter sem tema.
Future<TForm> _side(WidgetTester tester, TControl tile, Widget reference) async {
  tester.view.physicalSize = const Size(400, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 300;
  f
      .add(
        TFlowPanel()
          ..padding = 0
          ..gap = 0
          ..setBounds(0, 0, 400, 300),
      )
      .add(tile);
  await tester.pumpWidget(
    MaterialApp(
      theme: radTheme(),
      home: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 300, child: TFormView(form: f)),
          Builder(
            builder: (context) => Theme(
              data: Theme.of(context)
                  .copyWith(visualDensity: VisualDensity.standard, materialTapTargetSize: MaterialTapTargetSize.padded),
              child: Material(child: reference),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
  return f;
}

Rect _rect(WidgetTester tester, Type type, int i) => tester.getRect(find.byType(type).at(i));

void main() {
  for (final (name, make, ref, height) in <(String, TListTile Function(), Widget, double)>[
    ('uma linha', () => TListTile()..caption = 'Notificações', const ListTile(title: Text('Notificações')), 56),
    (
      'duas linhas, com ícones',
      () => TListTile()
        ..caption = 'Notificações'
        ..subtitle = 'Avisos dos estudos'
        ..icon = Icons.notifications
        ..trailingIcon = Icons.chevron_right,
      const ListTile(
        leading: Icon(Icons.notifications),
        title: Text('Notificações'),
        subtitle: Text('Avisos dos estudos'),
        trailing: Icon(Icons.chevron_right),
      ),
      72,
    ),
    (
      'três linhas',
      () => TListTile()
        ..caption = 'Notificações'
        ..subtitle = 'Avisos dos estudos'
        ..threeLine = true,
      const ListTile(title: Text('Notificações'), subtitle: Text('Avisos dos estudos'), isThreeLine: true),
      88,
    ),
    (
      'densa, com texto à direita',
      () => TListTile()
        ..caption = 'Total'
        ..trailingText = '4 €'
        ..dense = true,
      const ListTile(title: Text('Total'), trailing: Text('4 €'), dense: true),
      48,
    ),
  ]) {
    testWidgets('ListTile, $name: a altura e as posições do Flutter ($height px)', (tester) async {
      await _side(tester, make(), ref);
      final ours = _rect(tester, ListTile, 0), theirs = _rect(tester, ListTile, 1);
      expect(ours.size, theirs.size);
      expect(ours.height, height);
      for (final text in ['Notificações', 'Avisos dos estudos', 'Total', '4 €']) {
        final found = find.text(text);
        if (found.evaluate().isEmpty) continue;
        final a = tester.getRect(found.at(0)), b = tester.getRect(found.at(1));
        expect(a.topLeft - ours.topLeft, b.topLeft - theirs.topLeft, reason: text);
        expect(a.size, b.size, reason: text);
      }
    });
  }

  testWidgets('caixa: o CheckboxListTile do Flutter; tocar na linha muda o Checked e corre o OnChange', (tester) async {
    var changes = 0;
    final t = TListTile()
      ..caption = 'Lembrar-me'
      ..subtitle = 'Neste computador'
      ..icon = Icons.lock
      ..control = TTileControl.tcCheckBox
      ..onChange = (_) => changes++;
    await _side(
      tester,
      t,
      CheckboxListTile(
        value: false,
        onChanged: (_) {},
        title: const Text('Lembrar-me'),
        subtitle: const Text('Neste computador'),
        secondary: const Icon(Icons.lock),
      ),
    );
    expect(_rect(tester, ListTile, 0).size, _rect(tester, ListTile, 1).size);
    expect(_rect(tester, Checkbox, 0).left - _rect(tester, ListTile, 0).left, _rect(tester, Checkbox, 1).left);
    await tester.tap(find.text('Lembrar-me').first);
    await tester.pumpAndSettle();
    expect(t.checked, isTrue);
    expect(changes, 1);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
  });

  testWidgets('interruptor: o SwitchListTile do Flutter, com o interruptor no fim', (tester) async {
    final t = TListTile()
      ..caption = 'Modo escuro'
      ..control = TTileControl.tcSwitch
      ..checked = true;
    await _side(tester, t, SwitchListTile(value: true, onChanged: (_) {}, title: const Text('Modo escuro')));
    expect(_rect(tester, ListTile, 0).size, _rect(tester, ListTile, 1).size);
    expect(_rect(tester, Switch, 0).right, _rect(tester, Switch, 1).right);
    await tester.tap(find.text('Modo escuro').first);
    await tester.pumpAndSettle();
    expect(t.checked, isFalse);
  });

  testWidgets('rádio: no início, como no Flutter; o GroupName desmarca os outros do mesmo contentor', (tester) async {
    final a = TListTile()
      ..name = 'RadA'
      ..caption = 'Português'
      ..control = TTileControl.tcRadio
      ..groupName = 'lingua'
      ..checked = true;
    final f = await _side(
      tester,
      a,
      RadioGroup<bool>(
        groupValue: true,
        onChanged: (_) {},
        child: const RadioListTile<bool>(value: true, title: Text('Português')),
      ),
    );
    final panel = f.controls.single as TFlowPanel;
    final b = panel.add(
      TListTile()
        ..name = 'RadB'
        ..caption = 'English'
        ..control = TTileControl.tcRadio
        ..groupName = 'lingua',
    );
    final other = panel.add(
      TListTile()
        ..caption = 'Outro grupo'
        ..control = TTileControl.tcRadio
        ..groupName = 'tema'
        ..checked = true,
    );
    await tester.pumpAndSettle();
    expect(_rect(tester, ListTile, 0).height, _rect(tester, ListTile, 3).height);
    expect(_rect(tester, Radio<bool>, 0).left, _rect(tester, Radio<bool>, 3).left);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(b.checked, isTrue);
    expect(a.checked, isFalse);
    expect(other.checked, isTrue);
    // Tocar no que já está marcado não o desmarca.
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(b.checked, isTrue);
  });

  testWidgets('ControlSide: a caixa no início e o ícone no fim', (tester) async {
    final t = TListTile()
      ..caption = 'Aceito'
      ..icon = Icons.info
      ..control = TTileControl.tcCheckBox
      ..controlSide = TTileControlSide.csLeading;
    await _side(
      tester,
      t,
      CheckboxListTile(
        value: false,
        onChanged: (_) {},
        title: const Text('Aceito'),
        secondary: const Icon(Icons.info),
        controlAffinity: ListTileControlAffinity.leading,
      ),
    );
    expect(_rect(tester, Checkbox, 0).left, _rect(tester, Checkbox, 1).left);
    expect(tester.getRect(find.byIcon(Icons.info).at(0)).left, tester.getRect(find.byIcon(Icons.info).at(1)).left);
  });

  testWidgets('sem controlo, o toque corre o OnClick; desligado, não', (tester) async {
    var clicks = 0;
    final t = TListTile()
      ..caption = 'Abrir'
      ..onClick = (_) => clicks++;
    await _side(tester, t, const SizedBox());
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(clicks, 1);
    t.enabled = false;
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(clicks, 1);
  });

  testWidgets('OnTrailingClick: o TrailingIcon passa a botão (o IconButton do Flutter); o toque não corre o OnClick', (
    tester,
  ) async {
    var trailing = 0, clicks = 0;
    final t = TListTile()
      ..caption = 'Item 1'
      ..trailingIcon = Icons.favorite_border
      ..onClick = ((_) => clicks++)
      ..onTrailingClick = ((_) => trailing++);
    await _side(
      tester,
      t,
      ListTile(
        title: const Text('Item 1'),
        trailing: IconButton(icon: const Icon(Icons.favorite_border), onPressed: () {}),
        onTap: () {},
      ),
    );
    expect(find.byType(IconButton), findsNWidgets(2));
    expect(_rect(tester, ListTile, 0).size, _rect(tester, ListTile, 1).size);
    expect(
      _rect(tester, IconButton, 0).topLeft - _rect(tester, ListTile, 0).topLeft,
      _rect(tester, IconButton, 1).topLeft - _rect(tester, ListTile, 1).topLeft,
    );
    await tester.tap(find.byType(IconButton).first);
    await tester.pumpAndSettle();
    expect(trailing, 1);
    expect(clicks, 0);
    await tester.tap(find.text('Item 1').first);
    await tester.pumpAndSettle();
    expect(clicks, 1);
  });

  testWidgets('sem OnTrailingClick, o TrailingIcon é só um ícone, como antes', (tester) async {
    await _side(
      tester,
      TListTile()
        ..caption = 'Item'
        ..trailingIcon = Icons.chevron_right,
      const SizedBox(),
    );
    expect(find.byType(IconButton), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
  });

  testWidgets('sem AutoSize, a altura é a do Height', (tester) async {
    final t = TListTile()
      ..caption = 'Fixa'
      ..autoSize = false
      ..setBounds(0, 0, 300, 100);
    await _side(tester, t, const SizedBox());
    expect(tester.getSize(find.byWidgetPredicate((w) => w.key == ObjectKey(t))).height, 100);
  });
}
