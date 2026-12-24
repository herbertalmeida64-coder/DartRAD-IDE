// Projeto ▸ Publicar para Android…: a keystore (criar ou usar), a versão e o tipo de saída.
// O trabalho em si (keytool, key.properties, build.gradle, flutter build) está em
// lib/core/android_publish.dart e no StudioController.publishAndroid.
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/android_publish.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// Mostra o diálogo. Devolve o pedido, ou null se cancelar. As palavras-passe só existem
/// aqui e no pedido devolvido: o diálogo nunca as preenche sozinho.
Future<AndroidPublishRequest?> showPublishAndroidDialog(BuildContext context, AndroidPublishDefaults defaults) =>
    showIdeDialog<AndroidPublishRequest>(context, (c) => _PublishAndroidDialog(defaults: defaults));

/// Depois de compilar: o ficheiro produzido e o botão para abrir a pasta.
Future<void> showPublishedDialog(BuildContext context, String file, VoidCallback openFolder) => showIdeDialog<void>(
  context,
  (c) => AlertDialog(
    icon: Icon(Icons.check_circle_outline, size: 28, color: IdeColors.of(c).success),
    title: Text(tr('Publicação pronta')),
    content: SizedBox(
      width: 460,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IdeCodeBox(text: file),
          const SizedBox(height: IdeDims.gap12),
          IdeNote(
            file.endsWith('.aab')
                ? tr(
                    'Este App Bundle (.aab) é o ficheiro que se envia na Google Play Console. O DartRAD não o envia: és tu que o carregas lá.',
                  )
                : tr(
                    'Este APK assinado pode instalar-se diretamente num telemóvel Android. Para o Google Play usa o App Bundle (.aab).',
                  ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Fechar'))),
      FilledButton.icon(
        onPressed: () {
          Navigator.pop(c);
          openFolder();
        },
        icon: Icon(Icons.folder_open_outlined, size: IdeDims.icon),
        label: Text(tr('Abrir a pasta')),
      ),
    ],
  ),
);

class _PublishAndroidDialog extends StatefulWidget {
  const _PublishAndroidDialog({required this.defaults});
  final AndroidPublishDefaults defaults;

  @override
  State<_PublishAndroidDialog> createState() => _PublishAndroidDialogState();
}

class _PublishAndroidDialogState extends State<_PublishAndroidDialog> {
  late bool _create = !widget.defaults.existing;
  late final _path = TextEditingController(text: widget.defaults.keystorePath);
  late final _alias = TextEditingController(text: widget.defaults.alias);
  final _name = TextEditingController();
  final _org = TextEditingController();
  final _country = TextEditingController(text: 'PT');
  final _years = TextEditingController(text: '30');
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  final _keyPass = TextEditingController();
  late final _version = TextEditingController(text: widget.defaults.version.name);
  late final _build = TextEditingController(text: '${widget.defaults.version.build}');
  var _output = AndroidOutput.appBundle;
  var _showPasswords = false;

  /// O que falta em cada campo (a chave é o nome do campo: path, alias, name…).
  var _errors = <String, String>{};

  /// A chave de cada campo, para trazer para a vista o primeiro que estiver errado.
  final _fieldKeys = <String, GlobalKey>{};
  GlobalKey _fieldKey(String id) => _fieldKeys.putIfAbsent(id, GlobalKey.new);

  @override
  void dispose() {
    for (final c in [_path, _alias, _name, _org, _country, _years, _pass, _pass2, _keyPass, _version, _build]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Muda entre "Criar nova" e "Usar existente", trocando o caminho proposto.
  void _setMode(bool create) {
    setState(() {
      _errors = {};
      if (create == _create) return;
      _create = create;
      final d = widget.defaults;
      if (create && _path.text == d.keystorePath && d.existing) _path.text = d.newKeystorePath;
      if (!create && _path.text == d.newKeystorePath && d.existing) _path.text = d.keystorePath;
    });
  }

  Future<void> _browse() async {
    final current = _path.text.trim();
    final dir = current.isEmpty ? null : p.dirname(current);
    final types = [
      XTypeGroup(label: tr('Keystores Java'), extensions: const ['jks', 'keystore']),
    ];
    final String? chosen;
    if (_create) {
      chosen = (await getSaveLocation(
        acceptedTypeGroups: types,
        initialDirectory: dir,
        suggestedName: current.isEmpty ? 'upload-keystore.jks' : p.basename(current),
      ))?.path;
    } else {
      chosen = (await openFile(acceptedTypeGroups: types, initialDirectory: dir))?.path;
    }
    final file = chosen;
    if (file == null || !mounted) return;
    setState(() {
      _path.text = file;
      _errors.remove('path');
    });
  }

  /// O que está mal, campo a campo (vazio = pode publicar).
  Map<String, String> _validate() {
    final years = int.tryParse(_years.text.trim());
    final country = _country.text.trim();
    final version = validateVersionName(_version.text);
    final build = validateBuildNumber(_build.text);
    return {
      if (_path.text.trim().isEmpty) 'path': tr('Indica o ficheiro da keystore.'),
      if (!RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(_alias.text.trim()))
        'alias': tr('O alias usa só letras, números, _ . e - (por exemplo: upload).'),
      if (_create) ...{
        if (_name.text.trim().isEmpty) 'name': tr('Escreve o teu nome (ou o da empresa): fica no certificado.'),
        if (country.isNotEmpty && !RegExp(r'^[A-Za-z]{2}$').hasMatch(country))
          'country': tr('O país escreve-se com duas letras (PT, BR…), ou fica vazio.'),
        if (years == null || years < 25 || years > 100)
          'years': tr('A validade é de 25 a 100 anos (o Google Play pede pelo menos 25).'),
        if (_pass.text.length < 6)
          'pass': tr('A palavra-passe tem de ter pelo menos 6 carateres.')
        else if (_pass.text != _pass2.text)
          'pass2': tr('As duas palavras-passe não são iguais.'),
      } else if (_pass.text.isEmpty)
        'pass': tr('Escreve a palavra-passe da keystore.'),
      'version': ?version,
      'build': ?build,
    };
  }

  void _ok() {
    final errors = _validate();
    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      // O primeiro campo errado vem para a vista (só desliza se ele estiver fora dela).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _fieldKeys[errors.keys.first]?.currentContext;
        if (ctx == null) return;
        for (final policy in const [
          ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ]) {
          Scrollable.ensureVisible(ctx, alignmentPolicy: policy);
        }
      });
      return;
    }
    final path = _path.text.trim();
    final alias = _alias.text.trim();
    final country = _country.text.trim();
    final years = int.tryParse(_years.text.trim());
    final storePass = _pass.text;
    final keyPass = _create || _keyPass.text.isEmpty ? storePass : _keyPass.text;
    Navigator.pop(
      context,
      AndroidPublishRequest(
        create: _create
            ? NewKeystore(
                path: path,
                alias: alias,
                password: storePass,
                name: _name.text.trim(),
                organisation: _org.text.trim(),
                country: country,
                validityYears: years!,
              )
            : null,
        keystorePath: path,
        alias: alias,
        storePassword: storePass,
        keyPassword: keyPass,
        version: AppVersion(_version.text.trim(), int.parse(_build.text.trim())),
        output: _output,
      ),
    );
  }

  /// Um campo do diálogo. [id] é o nome com que os erros de [_validate] lhe chegam.
  Widget _field(
    TextEditingController c,
    String label, {
    required String id,
    bool secret = false,
    String? hint,
    bool autofocus = false,
  }) => TextField(
    key: _fieldKey(id),
    controller: c,
    obscureText: secret && !_showPasswords,
    autofocus: autofocus,
    enableSuggestions: !secret,
    autocorrect: !secret,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      errorText: _errors[id],
      errorMaxLines: 3,
      suffixIconConstraints: const BoxConstraints(minWidth: 34, maxHeight: 28),
      suffixIcon: !secret
          ? null
          : IconButton(
              icon: Icon(
                _showPasswords ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: IdeDims.iconTool,
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              tooltip: _showPasswords ? tr('Esconder as palavras-passe') : tr('Mostrar as palavras-passe'),
              onPressed: () => setState(() => _showPasswords = !_showPasswords),
            ),
    ),
    onChanged: (_) {
      if (_errors.containsKey(id)) setState(() => _errors.remove(id));
    },
    onSubmitted: (_) => _ok(),
  );

  /// Dois campos lado a lado, alinhados por cima (um erro por baixo de um não desce o outro).
  Widget _pair(Widget a, Widget b) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: a),
      const SizedBox(width: IdeDims.gap12),
      Expanded(child: b),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(tr('Publicar para Android')),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: SingleChildScrollView(child: _form())),
            // Os erros ficam por baixo de cada campo; aqui, fora da zona que desliza,
            // diz-se só que os há.
            if (_errors.isNotEmpty)
              IdeErrorText(
                _errors.length == 1
                    ? tr('Falta corrigir 1 campo (está assinalado acima).')
                    : trf('Falta corrigir {0} campos (estão assinalados acima).', [_errors.length]),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton.icon(
          onPressed: _ok,
          icon: Icon(Icons.rocket_launch_outlined, size: IdeDims.icon),
          label: Text(tr('Publicar')),
        ),
      ],
    );
  }

  /// Os campos: keystore, versão e tipo de saída.
  Widget _form() {
    const gap = SizedBox(height: IdeDims.gap12);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IdeSectionLabel(tr('Chave de assinatura (keystore)')),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(tr('Criar nova')), icon: const Icon(Icons.key_outlined)),
              ButtonSegment(
                value: false,
                label: Text(tr('Usar existente')),
                icon: const Icon(Icons.folder_open_outlined),
              ),
            ],
            selected: {_create},
            onSelectionChanged: (s) => _setMode(s.first),
          ),
        ),
        gap,
        IdePathField(
          key: _fieldKey('path'),
          controller: _path,
          label: tr('Ficheiro da keystore (.jks)'),
          browseTooltip: tr('Escolher ficheiro'),
          onBrowse: _browse,
          errorText: _errors['path'],
          onChanged: (_) {
            if (_errors.containsKey('path')) setState(() => _errors.remove('path'));
          },
          onSubmitted: (_) => _ok(),
        ),
        gap,
        _field(_alias, tr('Alias da chave'), id: 'alias', hint: 'upload'),
        gap,
        if (_create) ...[
          _pair(
            _field(_name, tr('Nome (CN)'), id: 'name', autofocus: true),
            _field(_org, tr('Organização (opcional)'), id: 'org'),
          ),
          gap,
          _pair(
            _field(_country, tr('País (2 letras)'), id: 'country', hint: 'PT'),
            _field(_years, tr('Validade (anos)'), id: 'years'),
          ),
          gap,
          _pair(
            _field(_pass, tr('Palavra-passe'), id: 'pass', secret: true),
            _field(_pass2, tr('Confirmar a palavra-passe'), id: 'pass2', secret: true),
          ),
          const SizedBox(height: IdeDims.gap8),
          IdeNote(
            tr(
              'Guarda uma cópia da keystore e da palavra-passe num sítio seguro. Se as perderes, não podes publicar atualizações desta app no Google Play.',
            ),
            icon: Icons.warning_amber_outlined,
            warning: true,
          ),
        ] else
          _pair(
            _field(_pass, tr('Palavra-passe da keystore'), id: 'pass', secret: true, autofocus: true),
            _field(_keyPass, tr('Palavra-passe da chave'), id: 'keyPass', secret: true, hint: tr('vazio = a mesma')),
          ),
        const SizedBox(height: IdeDims.gap16),
        IdeSectionLabel(tr('Versão')),
        _pair(
          _field(_version, tr('Nome da versão'), id: 'version', hint: '1.0.0'),
          _field(_build, tr('Número de compilação'), id: 'build', hint: '1'),
        ),
        const SizedBox(height: IdeDims.gap8),
        IdeNote(
          tr(
            'Fica no pubspec.yaml (version: nome+número). Cada envio para o Google Play tem de ter um número de compilação maior do que o anterior.',
          ),
        ),
        const SizedBox(height: IdeDims.gap16),
        IdeSectionLabel(tr('Saída')),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<AndroidOutput>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: AndroidOutput.appBundle,
                label: Text(tr('App Bundle (.aab)')),
                icon: const Icon(Icons.shop_outlined),
              ),
              ButtonSegment(value: AndroidOutput.apk, label: Text(tr('APK')), icon: const Icon(Icons.android)),
            ],
            selected: {_output},
            onSelectionChanged: (s) => setState(() => _output = s.first),
          ),
        ),
        const SizedBox(height: IdeDims.gap8),
        IdeNote(
          _output == AndroidOutput.appBundle
              ? tr('O App Bundle é o formato que o Google Play pede.')
              : tr('O APK instala-se diretamente num telemóvel (fora do Google Play).'),
        ),
        const SizedBox(height: IdeDims.gap12),
        IdeNote(
          tr(
            'A palavra-passe fica em android/key.properties, que o DartRAD põe no .gitignore. Nada é enviado para a internet.',
          ),
          icon: Icons.lock_outline,
        ),
      ],
    );
  }
}
