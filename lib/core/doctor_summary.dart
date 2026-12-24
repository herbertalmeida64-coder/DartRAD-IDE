import '../l10n/ide_l10n.dart';

// O controlador já recolhe as linhas e o código de saída. O resumo não lança o Flutter.
typedef DoctorResult = ({int code, List<String> lines});

final _ansi = RegExp(r'\x1B\[[0-9;]*m');
final _heading = RegExp(r'^\[([^\s\]])\]\s*(.+)$');

/// As recomendações nunca interpolam caminhos ou mensagens do processo.
/// As linhas originais continuam disponíveis à parte para o diagnóstico.
String doctorSummary(DoctorResult result) {
  if (result.code < 0) {
    return tr('Não foi possível iniciar o Flutter doctor. Verifique a pasta do Flutter SDK nas Opções.');
  }
  final findings = <String>{};
  var lastLine = '';
  var reportedProblems = false;
  var android = false;
  var licenses = false;
  var cli = false;
  var java = false;
  var readingAndroid = false;
  for (final raw in result.lines) {
    for (final text in raw.split('\n')) {
      final line = text.replaceAll(_ansi, '').trim().toLowerCase();
      if (line.isEmpty) continue;
      lastLine = line;
      if (line.contains('doctor found issues in')) reportedProblems = true;
      final header = _heading.firstMatch(line);
      if (header != null) {
        readingAndroid = false;
        // Um visto confirma só esta verificação. O resultado global vem no fim.
        if ('✓√v'.contains(header[1]!)) continue;
        final title = header[2]!;
        if (header[1] == '☠') {
          findings.add(tr('Uma verificação falhou. Consulte a saída e volte a correr o Flutter doctor.'));
        } else if (title.startsWith('android toolchain') || title.startsWith('android sdk')) {
          readingAndroid = android = true;
        } else if (title.startsWith('android studio')) {
          findings.add(tr('Verifique a instalação do Android Studio.'));
        } else if (title.startsWith('visual studio') && !title.startsWith('visual studio code')) {
          findings.add(
            tr('Verifique as ferramentas de C++ para desktop e o Windows SDK no Visual Studio Installer.'),
          );
        } else if (title.startsWith('chrome') || title.startsWith('edge')) {
          findings.add(tr('Verifique o Chrome ou o Edge para executar aplicações Web.'));
        } else if (title.startsWith('connected device')) {
          findings.add(tr('Verifique a ligação ao dispositivo ou inicie um emulador.'));
        } else if (title.startsWith('network resources')) {
          findings.add(tr('Verifique a ligação à rede.'));
        } else if (title.startsWith('flutter')) {
          findings.add(tr('Verifique a pasta e a versão do Flutter SDK.'));
        } else {
          findings.add(tr('Consulte a verificação assinalada na saída.'));
        }
      }
      if (readingAndroid) {
        if (line.contains('cmdline-tools') || line.contains('sdkmanager')) cli = true;
        if (line.contains('license') && !line.contains('all accepted')) licenses = true;
        if (line.contains('java') || line.contains('jdk')) java = true;
      }
    }
  }
  if (android) {
    if (cli) {
      findings.add(tr('Verifique as cmdline-tools no gestor do Android SDK.'));
    }
    if (licenses) {
      findings.add(
        tr(
          'Aceite as licenças do Android SDK no terminal (flutter doctor --android-licenses). O DartRAD não as aceita por si.',
        ),
      );
    }
    if (java) {
      findings.add(tr('Verifique o JDK usado para Android.'));
    }
    if (!cli && !licenses && !java) {
      findings.add(tr('Verifique a pasta e as ferramentas instaladas do Android SDK.'));
    }
  }
  if (findings.isNotEmpty) return findings.join('\n');
  if (result.code != 0 || reportedProblems) {
    return tr('O Flutter indicou um problema. Consulte os detalhes na saída.');
  }
  if (lastLine != '• no issues found!' && lastLine != 'no issues found!') {
    return tr('O resultado está incompleto. Volte a correr o Flutter doctor.');
  }
  return tr('O Flutter não encontrou problemas.');
}
