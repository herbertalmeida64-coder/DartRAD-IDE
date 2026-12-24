// m4-importador-1-3-30: no material_ui, o DefaultTabController de app_bar.3, tab_bar.0, tab_bar.2,
// tab_bar.onFocusChange e tab_bar.onHover abre no separador 1 (`initialIndex: 1`). O conversor não o
// lia: o TPageControl abria no 0. Em app_bar.3 aparecia a lista «Cloud 0…» em vez de «Beach 0…», e em
// todos a cor do separador escolhido ficava trocada (390 defeitos em 11 ecrãs em fa245501). O
// TPageControl passa a abrir no separador do `initialIndex` (ActivePageIndex). O TabBarView do
// NestedTabBar (tab_bar.2), com um TabController próprio sem initialIndex, continua no 0.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

/// O original do material_ui, tal como está no corpus (com o cabeçalho de licença).
String _original(String nome) =>
    File('test/fixtures/material_ui/$nome.dart.txt').readAsStringSync().replaceAll('\r\n', '\n');

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

/// Os TPageControl dos ecrãs do original [nome], por ecrã.
Map<String, List<CompModel>> _abas(String nome) => {
      for (final s in importFlutterSource(_original(nome)).screens)
        s.form.name: _todos(s.form).where((c) => c.type == 'TPageControl').toList(),
    };

void main() {
  for (final nome in const ['app_bar.3', 'tab_bar.0', 'tab_bar.2', 'tab_bar.onFocusChange', 'tab_bar.onHover']) {
    test('$nome: o TPageControl do DefaultTabController abre no separador 1 (initialIndex: 1)', () {
      final porEcra = _abas(nome);
      final doController = porEcra.entries.where((e) => e.key != 'FormNestedTabBar').expand((e) => e.value).toList();
      expect(doController, isNotEmpty, reason: 'ecrãs: ${porEcra.keys}');
      for (final pc in doController) {
        expect(pc.props['ActivePageIndex'], 1, reason: '${pc.name}: ${pc.props}');
      }
    });
  }

  test('tab_bar.2: o TabBarView do NestedTabBar (TabController sem initialIndex) continua no separador 0', () {
    final nested = _abas('tab_bar.2')['FormNestedTabBar'] ?? const <CompModel>[];
    for (final pc in nested) {
      expect(pc.props['ActivePageIndex'] ?? 0, 0, reason: '${pc.name}: ${pc.props}');
    }
  });

  test('um DefaultTabController sem initialIndex abre no 0, e um initialIndex fora das abas não conta', () {
    String fonte(String extra) => '''
import 'package:flutter/material.dart';

class Abas extends StatelessWidget {
  const Abas({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      $extra
      length: 2,
      child: Scaffold(
        appBar: AppBar(bottom: const TabBar(tabs: [Tab(text: 'A'), Tab(text: 'B')])),
        body: const TabBarView(children: [Text('a'), Text('b')]),
      ),
    );
  }
}
''';
    CompModel abas(String extra) =>
        _todos(importFlutterSource(fonte(extra)).screens.single.form).firstWhere((c) => c.type == 'TPageControl');
    expect(abas('').props.containsKey('ActivePageIndex'), isFalse);
    expect(abas('initialIndex: 0,').props.containsKey('ActivePageIndex'), isFalse);
    expect(abas('initialIndex: 1,').props['ActivePageIndex'], 1);
    expect(abas('initialIndex: 5,').props.containsKey('ActivePageIndex'), isFalse);
  });
}
