// Exceção (3) do lote 93 (Líder, 18/12/2026): o FormTabControllerExample do material_ui (tab_controller.1.dart)
// passou a ficar com o DefaultTabController inteiro num host (o _readsTabController da m4-importador-1-3-38), com +9
// nós em hosts. A prova pedida: no convertido novo, o onTabChanged do DefaultTabControllerListener corre. Na base,
// o ouvinte ficava sem DefaultTabController por cima (o DefaultTabController.maybeOf dava null): em depuração o
// original lança «No DefaultTabController», e em release o onTabChanged nunca corria.
// (1) o conversor deixa o DefaultTabController e o ouvinte juntos no mesmo host; (2) no runtime, esse host com a
// mesma árvore chama o onTabChanged quando se escolhe outro separador.
@Timeout(Duration(minutes: 2))
library;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/runtime/dartrad.dart' as rt;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// O exemplo do material_ui (tab_controller.1.dart), reduzido ao ecrã e ao ouvinte.
const _src = r'''
import 'package:flutter/material.dart';

class TabControllerExample extends StatelessWidget {
  const TabControllerExample({required this.tabs, super.key});

  final List<Tab> tabs;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: tabs.length,
      child: DefaultTabControllerListener(
        onTabChanged: (int index) {
          debugPrint('tab changed: $index');
        },
        child: Scaffold(
          appBar: AppBar(bottom: TabBar(tabs: tabs)),
          body: TabBarView(
            children: tabs.map((Tab tab) {
              return Center(child: Text('${tab.text!} Tab'));
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class DefaultTabControllerListener extends StatefulWidget {
  const DefaultTabControllerListener({required this.onTabChanged, required this.child, super.key});

  final ValueChanged<int> onTabChanged;
  final Widget child;

  @override
  State<DefaultTabControllerListener> createState() => _DefaultTabControllerListenerState();
}

class _DefaultTabControllerListenerState extends State<DefaultTabControllerListener> {
  TabController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final TabController? defaultTabController = DefaultTabController.maybeOf(context);
    if (defaultTabController != _controller) {
      _controller?.removeListener(_listener);
      _controller = defaultTabController;
      _controller?.addListener(_listener);
    }
  }

  void _listener() {
    final TabController? controller = _controller;
    if (controller == null || controller.indexIsChanging) return;
    widget.onTabChanged(controller.index);
  }

  @override
  void dispose() {
    _controller?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
''';

/// O mesmo ouvinte do exemplo, para o runtime (o código do host chama-o pelo nome).
class DefaultTabControllerListener extends StatefulWidget {
  const DefaultTabControllerListener({required this.onTabChanged, required this.child, super.key});

  final ValueChanged<int> onTabChanged;
  final Widget child;

  @override
  State<DefaultTabControllerListener> createState() => _DefaultTabControllerListenerState();
}

class _DefaultTabControllerListenerState extends State<DefaultTabControllerListener> {
  TabController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final TabController? defaultTabController = DefaultTabController.maybeOf(context);
    if (defaultTabController != _controller) {
      _controller?.removeListener(_listener);
      _controller = defaultTabController;
      _controller?.addListener(_listener);
    }
  }

  void _listener() {
    final TabController? controller = _controller;
    if (controller == null || controller.indexIsChanging) return;
    widget.onTabChanged(controller.index);
  }

  @override
  void dispose() {
    _controller?.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  test('o conversor deixa o DefaultTabController e o ouvinte juntos no mesmo host', () {
    final s = importFlutterSource(_src).screens.firstWhere((x) => x.className == 'TabControllerExample');
    final i = s.code.indexOf('.builder = (context) =>');
    expect(i, greaterThanOrEqualTo(0), reason: s.code);
    final host = s.code.substring(i);
    final dtc = host.indexOf('DefaultTabController(');
    final ouvinte = host.indexOf('DefaultTabControllerListener(');
    expect(dtc, greaterThanOrEqualTo(0), reason: s.code);
    expect(ouvinte, greaterThan(dtc), reason: 'o ouvinte tem de ficar DENTRO do DefaultTabController\n${s.code}');
    expect(s.form.descendants.where((c) => c.type == 'TWidgetHost'), hasLength(1), reason: s.code);
  });

  testWidgets('no runtime, o host com essa árvore chama o onTabChanged ao escolher outro separador', (tester) async {
    final mudancas = <int>[];
    const tabs = <Tab>[Tab(text: 'Zeroth'), Tab(text: 'First'), Tab(text: 'Second')];
    final f = rt.TForm()
      ..width = 400
      ..height = 600
      ..titleBar = false;
    f.add(
      rt.TWidgetHost()
        ..align = rt.TAlign.alClient
        // (a árvore que o conversor deixa no builder do host, com o onTabChanged a registar)
        ..builder = (context) => Material(
          type: MaterialType.transparency,
          child: DefaultTabController(
            length: tabs.length,
            child: DefaultTabControllerListener(
              onTabChanged: mudancas.add,
              child: Scaffold(
                appBar: AppBar(bottom: const TabBar(tabs: tabs)),
                body: TabBarView(children: [for (final t in tabs) Center(child: Text('${t.text!} Tab'))]),
              ),
            ),
          ),
        ),
    );
    await tester.pumpWidget(MaterialApp(home: rt.TFormView(form: f)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('First'));
    await tester.pumpAndSettle();
    expect(mudancas, [1]);
    await tester.tap(find.text('Second'));
    await tester.pumpAndSettle();
    expect(mudancas, [1, 2]);
  });

  // (os +4 nós do appflowy na medição contra o master 64a1930f, 19/12: a -38 põe um DefaultTabController à volta
  // de um TabBar que fica num host sem controlador por cima, no form_file_upload_menu, no
  // form_mobile_file_upload_menu e nos 2 hosts do form_upload_image_menu. A prova: sem ele, o TabBar no host lança
  // «No TabController for TabBar»; com ele à volta, abre.)
  group('um TabBar num TWidgetHost', () {
    rt.TForm forma(Widget Function(BuildContext) builder) {
      final f = rt.TForm()
        ..width = 400
        ..height = 300
        ..titleBar = false;
      f.add(
        rt.TWidgetHost()
          ..align = rt.TAlign.alTop
          ..height = 48
          ..autoSize = false
          ..builder = builder,
      );
      return f;
    }

    const tabs = <Tab>[Tab(text: 'Ficheiro'), Tab(text: 'Ligação')];

    testWidgets('sem DefaultTabController por cima: lança «No TabController for TabBar» (como no master)', (tester) async {
      final f = forma((context) => const Material(type: MaterialType.transparency, child: TabBar(tabs: tabs)));
      await tester.pumpWidget(MaterialApp(home: rt.TFormView(form: f)));
      final erro = tester.takeException();
      expect(erro, isA<FlutterError>());
      expect('$erro', contains('No TabController for TabBar'));
    });

    testWidgets('com o DefaultTabController à volta, dentro do host (a -38): abre sem erro', (tester) async {
      final f = forma(
        (context) => const Material(
          type: MaterialType.transparency,
          child: DefaultTabController(length: 2, child: TabBar(tabs: tabs)),
        ),
      );
      await tester.pumpWidget(MaterialApp(home: rt.TFormView(form: f)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Ficheiro'), findsOneWidget);
      expect(find.text('Ligação'), findsOneWidget);
    });
  });
}
