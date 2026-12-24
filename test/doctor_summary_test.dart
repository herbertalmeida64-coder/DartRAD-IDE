// Fatia 3. Só linhas injetadas, sem lançar o Flutter.
import 'package:dartrad_studio/core/doctor_summary.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/tool_failure_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String inEnglish(DoctorResult result) {
  final old = ideLanguage.value;
  try {
    ideLanguage.value = 'en';
    return doctorSummary(result);
  } finally {
    ideLanguage.value = old;
  }
}

void main() {
  test('o aviso das licenças segue o idioma do IDE e indica o comando manual', () {
    final old = ideLanguage.value;
    addTearDown(() => ideLanguage.value = old);
    const result = (code: 0, lines: ['[!] Android toolchain', 'Some Android licenses not accepted.']);
    for (final lang in ['pt', 'en']) {
      ideLanguage.value = lang;
      final summary = doctorSummary(result);
      expect(summary, contains('flutter doctor --android-licenses'));
      expect(
        summary,
        contains(lang == 'en' ? 'DartRAD does not accept them for you' : 'O DartRAD não as aceita por si'),
      );
    }
  });

  test('só o fecho explícito confirma o sucesso do diagnóstico', () {
    for (final lines in [
      ['• No issues found!'],
      ['No issues found!'],
      for (final mark in ['✓', '√', 'v']) ['[$mark] Flutter', '\x1b[32m•\x1b[0m No issues found!', ''],
    ]) {
      expect(doctorSummary((code: 0, lines: lines)), 'O Flutter não encontrou problemas.');
      expect(inEnglish((code: 0, lines: lines)), 'Flutter found no issues.');
    }
  });

  test('um visto isolado não confirma o diagnóstico completo nos dois idiomas', () {
    for (final mark in ['✓', '√', 'v']) {
      final result = (code: 0, lines: ['[$mark] Flutter']);
      expect(doctorSummary(result), contains('incompleto'));
      expect(inEnglish(result), contains('incomplete'));
    }
  });

  test('cores, detalhe e repetição não escondem um problema com código de saída zero', () {
    const result = (
      code: 0,
      lines: [
        'Doctor summary (to see all details, run flutter doctor -v):',
        '[✓] Flutter (Channel stable)',
        '\x1b[33m[!]\x1b[0m Android toolchain - develop for Android devices',
        '    ! Some Android licenses not accepted.',
        '[X] Visual Studio - develop Windows apps',
        '[✗] Visual Studio - develop Windows apps',
        '[✓] Chrome - develop for the web',
        '! Doctor found issues in 2 categories.',
      ],
    );
    final pt = doctorSummary(result);
    final en = inEnglish(result);
    expect(pt, contains('licenças'));
    expect(pt, contains('C++'));
    expect(pt, isNot(contains('Chrome')));
    expect('Visual Studio'.allMatches(pt).length, 1);
    expect(en, contains('licenses'));
    expect(en, isNot(contains('licenças')));
    expect(en, contains('C++'));
    expect(pt, isNot(contains('sdkmanager')));
  });

  test('não confunde Android Studio com o SDK nem recomenda reinstalar tudo', () {
    final summary = doctorSummary((
      code: 0,
      lines: [
        '[!] Android Studio (not installed)',
        '[✗] Android toolchain - develop for Android devices',
        '    ✗ cmdline-tools component is missing',
        '[!] Chrome - develop for the web',
        '[!] Connected device',
        '[!] Network resources',
      ],
    ));
    for (final word in ['Android Studio', 'cmdline-tools', 'Chrome', 'dispositivo', 'rede']) {
      expect(summary, contains(word));
    }
  });

  test('uma falha, um resultado incompleto ou desconhecido nunca dão um falso sucesso', () {
    for (final result in [
      (code: -1, lines: ['Falha ao iniciar']),
      (code: 1, lines: ['[✓] Flutter']),
      (code: 1, lines: ['• No issues found!']),
      (code: 0, lines: ['[✓] Flutter', '[~] Outro problema']),
      (code: 0, lines: ['[~] Outro problema', '• No issues found!']),
      (code: 0, lines: ['[!] Chrome', '• No issues found!']),
      (code: 0, lines: ['! Doctor found issues in 1 category.', '• No issues found!']),
      (code: 0, lines: ['Unexpected message: No issues found!']),
      (code: 0, lines: <String>[]),
      (code: 0, lines: ['Doctor summary:']),
      (code: 0, lines: ['[✓] Flutter', '! Doctor found issues in 1 category.']),
      (code: 0, lines: ['[☠] Outra ferramenta']),
      (code: 0, lines: ['[!] ferramenta com /caminho/privado']),
    ]) {
      final pt = doctorSummary(result);
      expect(pt, isNotEmpty);
      expect(pt, isNot(contains('não encontrou problemas')));
      expect(pt, isNot(contains('privado')));
      expect(inEnglish(result), isNot(contains('found no issues')));
    }
  });

  test('a ligação ao SDK e o JDK têm orientações próprias', () {
    expect(
      doctorSummary((code: 0, lines: ['[✗] Android toolchain', 'Unable to locate Android SDK'])),
      contains('Android SDK'),
    );
    expect(
      doctorSummary((code: 0, lines: ['[!] Android toolchain', 'Unable to find bundled Java version'])),
      contains('JDK'),
    );
    expect(doctorSummary((code: -1, lines: <String>[])), contains('iniciar'));
  });

  testWidgets('a janela mantém as linhas originais e mostra o resumo em inglês', (tester) async {
    final previous = ideLanguage.value;
    addTearDown(() => ideLanguage.value = previous);
    ideLanguage.value = 'en';
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Text('IDE'))));
    final context = tester.element(find.text('IDE'));
    const lines = ['[✓] Flutter', '[✓] Chrome', '• No issues found!'];
    final dialog = showDoctorResult(context, (code: 0, lines: lines));
    await tester.pumpAndSettle();
    expect(find.text('Flutter found no issues.'), findsOneWidget);
    expect(find.text('Full output'), findsOneWidget);
    expect(find.text(lines.join('\n')), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await dialog;
  });
}
