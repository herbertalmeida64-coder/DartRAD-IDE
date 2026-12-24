// A caixa que aprova a escrita de código por um agente externo: diz quantas linhas e deixa a barra de
// deslocamento à vista. (À parte: testWidgets corta o HttpClient, que o teste da API local usa.)
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a caixa diz quantas linhas e deixa a barra de deslocamento à vista', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () => confirmAssistantEdit(c, 'agente externo', List.filled(60, 'x').join('\n')),
          child: const Text('abrir'),
        ),
      ),
    ));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(find.text('60 linhas'), findsOneWidget);
    final barra = t.widget<Scrollbar>(find.byWidgetPredicate((w) => w is Scrollbar && w.thumbVisibility == true));
    expect(barra.controller, isNotNull);
  });
}
