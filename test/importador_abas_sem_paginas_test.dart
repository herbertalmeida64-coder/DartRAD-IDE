// m4-importador-1-3-38: no material_ui, o tabs/tab_bar.3 (FormTabBarApp4 e FormTabBarExample4) não abria na medição
// oficial de 5c38a9bd: «No TabController for TabBar». O build é DefaultTabController(length: 20, child: Scaffold(…))
// com a TabBar num NotificationListener+Stack do AppBar.bottom e sem TabBarView. O caso do DefaultTabController converte
// o filho, e o Scaffold ficava num host SEM o controlador (o embrulho dos hosts, _hostWrap, só servia ao ecrã que se
// embrulha num return antecipado). Sem páginas, o DefaultTabController fica à volta de cada host lá de dentro.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

/// O código do host [nome] (de `nome.builder = (context) =>` até ao fim), com os espaços juntos.
String _host(ImportedScreen s, String nome) {
  final i = s.code.indexOf('$nome.builder = (context) =>');
  expect(i, isNonNegative, reason: s.code);
  return s.code.substring(i).replaceAll(RegExp(r'\s+'), ' ');
}

void main() {
  test('tab_bar.3 (material_ui): o host do Scaffold leva o DefaultTabController(length: 20) à volta', () {
    final fonte = File('test/fixtures/material_ui/tab_bar.3.dart.txt').readAsStringSync();
    final ecra = importFlutterSource(fonte).screens.singleWhere((s) => s.className == 'TabBarExample');
    final host = _host(ecra, 'hostScaffold');
    // (o controlador vem à volta do Scaffold, antes dele)
    expect(host, contains('DefaultTabController( length: 20, child: Scaffold('), reason: host.substring(0, 300));
  });

  test('com TabBarView continua um TPageControl, sem o DefaultTabController no código', () {
    final ecra = importFlutterSource('''
import 'package:flutter/material.dart';

class Abas extends StatelessWidget {
  const Abas({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(bottom: const TabBar(tabs: [Tab(text: 'Um'), Tab(text: 'Dois')])),
        body: const TabBarView(children: [Text('um'), Text('dois')]),
      ),
    );
  }
}
''').screens.single;
    expect(ecra.form.descendants.where((c) => c.type == 'TPageControl'), hasLength(1));
    expect(ecra.code, isNot(contains('DefaultTabController(')));
  });
  // tab_controller.1 (FormTabControllerExample): «No DefaultTabController for TFrameDefaultTabControllerListener». Debaixo
  // do DefaultTabController há um widget do próprio ficheiro (DefaultTabControllerListener) que lê
  // DefaultTabController.maybeOf no didChangeDependencies; passava a moldura, e no nativo não há DefaultTabController
  // por cima (o TPageControl faz as vezes dele). Fica tudo num host, com o controlador (critério 4: volta ao host).
  test('tab_controller.1 (material_ui): um widget do ficheiro que lê o DefaultTabController fica num host com ele', () {
    final fonte = File('test/fixtures/material_ui/tab_controller.1.dart.txt').readAsStringSync();
    final ecra = importFlutterSource(fonte).screens.singleWhere((s) => s.className == 'TabControllerExample');
    final hosts = ecra.form.descendants.where((c) => c.type == 'TWidgetHost').toList();
    expect(hosts, hasLength(1), reason: ecra.code);
    final host = _host(ecra, hosts.single.name[0].toLowerCase() + hosts.single.name.substring(1));
    expect(host, contains('DefaultTabController('), reason: host.substring(0, 300));
    expect(host, contains('DefaultTabControllerListener('), reason: host.substring(0, 300));
    expect(ecra.form.descendants.where((c) => c.type == 'TPageControl'), isEmpty);
    expect(ecra.form.descendants.where((c) => c.type.startsWith('TFrame')), isEmpty);
  });
}
