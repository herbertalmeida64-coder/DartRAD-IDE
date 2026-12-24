// O IDE lê o runtime e as unidades opcionais dos assets ao arrancar (lib/main.dart).
// Uma unidade nova que não esteja na lista de assets do pubspec.yaml só rebenta no
// exe compilado ("Unable to load asset"), nunca nos testes: este teste apanha-o antes.
import 'dart:io';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ui/logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('o runtime e todas as unidades opcionais estão nos assets do pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    for (final file in ['dartrad.dart', for (final u in radUnits.values) ...u.files]) {
      expect(pubspec, contains('    - lib/runtime/$file'), reason: 'falta lib/runtime/$file nos assets');
      expect(File('lib/runtime/$file').existsSync(), isTrue, reason: 'não existe lib/runtime/$file');
    }
  });

  testWidgets('o ícone do produto desenha-se nas duas variantes', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [DartRadLogo(size: 40), DartRadLogo(size: 96)]),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(DartRadLogo).first), const Size(40, 40));
    expect(tester.getSize(find.byType(DartRadLogo).last), const Size(96, 96));
  });
}
