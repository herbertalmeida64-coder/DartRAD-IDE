// OS DIÁLOGOS DO GIT (m5-ide-1-2-4, fatia 1): Git ▸ Commit…, Git ▸ Histórico e Git ▸ Iniciar
// repositório. Tudo pelo GitState (lib/ide/git_state.dart) e pela lista de comandos permitidos.
import 'package:flutter/material.dart';

import '../core/git_local.dart';
import '../ide/controller.dart';
import '../ide/project_files.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// O texto de [r] na língua do IDE: as recusas do IDE traduzem-se; a saída do git passa como veio.
// (o motivo de «Recusado: {0}.» vem do core em português e traduz-se; os outros valores, como os
// caminhos, passam como estão)
String gitResultText(GitResult r) => r.args.isEmpty
    ? tr(r.output)
    : trf(r.output, r.output == 'Recusado: {0}.' ? [for (final a in r.args) a is String ? trLinha(a) : a] : r.args);

Future<bool?> _confirmSecret(BuildContext context, String path) => showIdeDialog<bool>(
  context,
  (c) => AlertDialog(
    key: const ValueKey('git-secret-confirm'),
    title: Text(tr('Juntar um ficheiro que parece um segredo?')),
    content: Text(
      trf('"{0}" pode ter palavras-passe ou chaves. Num repositório partilhado ficam à vista de todos.', [path]),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancelar'))),
      FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Juntar'))),
    ],
  ),
);

/// Git ▸ Commit…: os ficheiros mudados com caixa (os gerados e os que parecem segredos vêm
/// desmarcados; marcar um segredo pede confirmação), a mensagem e o botão Commit. Num repositório
/// acima do projeto mostra a raiz e quantos ficheiros de fora não entram.
Future<void> showCommitDialog(BuildContext context, StudioController ctl) async {
  final git = ctl.git;
  if (git == null || !git.hasRepo) return;
  await git.refresh();
  if (!context.mounted) return;
  final items = git.commitItems(isGenerated: (rel) => generatedReason(rel) != null);
  final checked = {for (final i in items) i.path: i.checked};
  final msg = TextEditingController();
  var busy = false; // um clique de cada vez: o segundo não faz um segundo commit
  String? msgError;
  await showIdeDialog<void>(
    context,
    owned: [msg],
    (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        key: const ValueKey('git-commit'),
        title: Text(trf('Commit (ramo {0})', [git.branch ?? '—'])),
        content: SizedBox(
          width: 640,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (git.repoAbove) IdeNote(trf('Repositório em: {0}', [git.root])),
              if (items.isEmpty) IdeNote(tr('Nada mudou no projeto.')),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final i in items)
                      CheckboxListTile(
                        key: ValueKey('git-item-${i.path}'),
                        dense: true,
                        value: checked[i.path],
                        title: Text('${i.mark}  ${i.path}'),
                        subtitle: i.secret
                            ? Text(tr('Parece um segredo: fica fora, a não ser que o marques.'))
                            : i.generated
                            ? Text(tr('Gerado pelo IDE.'))
                            : null,
                        onChanged: (v) async {
                          if (v == true && i.secret && await _confirmSecret(c, i.path) != true) return;
                          setState(() => checked[i.path] = v ?? false);
                        },
                      ),
                  ],
                ),
              ),
              if (git.outsideCount > 0)
                IdeNote(trf('Fora do projeto, não entram: {0} ficheiro(s).', [git.outsideCount])),
              const SizedBox(height: IdeDims.gap8),
              TextField(
                key: const ValueKey('git-message'),
                controller: msg,
                minLines: 2,
                maxLines: 5,
                decoration: InputDecoration(labelText: tr('Mensagem'), errorText: msgError),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Cancelar'))),
          FilledButton(
            key: const ValueKey('git-do-commit'),
            onPressed: busy
                ? null
                : () async {
              if (busy) return; // o segundo clique pode chegar antes de o botão se redesenhar desligado
              final paths = [
                for (final e in checked.entries)
                  if (e.value) e.key,
              ];
              if (msg.text.trim().isEmpty) {
                setState(() => msgError = tr('Escreve a mensagem do commit.'));
                return;
              }
              if (paths.isEmpty) {
                setState(() => msgError = tr('Escolhe pelo menos um ficheiro.'));
                return;
              }
              busy = true;
              setState(() => msgError = null);
              final GitResult r;
              try {
                r = await git.commit(paths, msg.text.trim());
              } on Object catch (e) {
                // O git não arrancou (ou outra falha): diz-se, e o botão volta a ficar ligado.
                ctl.log(trf('O commit não foi feito: {0}', ['$e']), MsgKind.error);
                busy = false;
                if (c.mounted) setState(() {});
                return;
              }
              ctl.log(r.output.isEmpty ? tr('Commit feito.') : gitResultText(r), r.ok ? MsgKind.success : MsgKind.error);
              if (r.identityMissing) {
                ctl.log(
                  tr(
                    'O git precisa do teu nome e do teu email. Num terminal: git config --global user.name "O teu nome" '
                    'e git config --global user.email "o.teu@email". O IDE não os escreve.',
                  ),
                  MsgKind.warning,
                );
              }
              try {
                await ctl.refreshGit();
              } on Object catch (e) {
                // O commit já se fez (ou falhou): uma releitura que falha não deixa o botão desligado.
                ctl.log(trf('O estado do git não se leu: {0}', ['$e']), MsgKind.warning);
              }
              if (!c.mounted) return;
              if (r.ok) {
                Navigator.pop(c);
              } else {
                setState(() => busy = false);
              }
            },
            child: Text(tr('Commit')),
          ),
        ],
      ),
    ),
  );
}

/// Git ▸ Histórico: os últimos 50 commits; um clique mostra o diff desse commit (só leitura).
Future<void> showHistoryDialog(BuildContext context, StudioController ctl) async {
  final git = ctl.git;
  if (git == null || !git.hasRepo) return;
  final commits = await git.history();
  if (!context.mounted) return;
  String? diff;
  var asked = 0; // o diff do último clique é o que fica (dois cliques rápidos não trocam a ordem)
  await showIdeDialog<void>(
    context,
    (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        key: const ValueKey('git-history'),
        title: Text(tr('Histórico')),
        content: SizedBox(
          width: 760,
          height: 460,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 300,
                child: commits.isEmpty
                    ? IdeNote(tr('Ainda não há commits.'))
                    : ListView(
                        children: [
                          for (final g in commits)
                            ListTile(
                              dense: true,
                              title: Text(g.subject, maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text('${g.hash}  ${g.date}  ${g.author}'),
                              // O hash vem do log (nunca do texto do utilizador).
                              onTap: () async {
                                final mine = ++asked;
                                setState(() => diff = tr('A ler…'));
                                String d;
                                try {
                                  d = await git.commitDiff(g.hash);
                                } on Object catch (e) {
                                  d = trf('Não foi possível ler o diff: {0}', ['$e']);
                                }
                                if (!c.mounted || mine != asked) return;
                                setState(() => diff = d);
                              },
                            ),
                        ],
                      ),
              ),
              const VerticalDivider(width: 1),
              Expanded(child: SingleChildScrollView(child: DiffText(diff ?? ''))),
            ],
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Fechar')))],
      ),
    ),
  );
}

/// Botão direito ▸ Ver alterações: o `git diff` de [path], só de leitura.
Future<void> showFileDiffDialog(BuildContext context, StudioController ctl, String path) async {
  final git = ctl.git;
  if (git == null) return;
  final d = await git.fileDiff(path);
  if (!context.mounted) return;
  await showIdeDialog<void>(
    context,
    (c) => AlertDialog(
      key: const ValueKey('git-file-diff'),
      title: Text(trf('Alterações em {0}', [ctl.relPath(path)])),
      content: SizedBox(
        width: 760,
        height: 460,
        child: SingleChildScrollView(child: DiffText(d.isEmpty ? tr('Sem alterações por gravar no git.') : d)),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Fechar')))],
    ),
  );
}

/// Git ▸ Iniciar repositório…: só a pedido; propõe o .gitignore (aceite ou não); sem commit.
Future<void> initRepository(BuildContext context, StudioController ctl) async {
  final git = ctl.git;
  if (git == null || git.hasRepo || !git.available || !git.trusted) return;
  var withIgnore = true;
  final ok = await showIdeDialog<bool>(
    context,
    (c) => StatefulBuilder(
      builder: (c, setState) => AlertDialog(
        key: const ValueKey('git-init'),
        title: Text(tr('Iniciar repositório')),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Cria um repositório git na pasta do projeto. Não faz nenhum commit.')),
              CheckboxListTile(
                key: const ValueKey('git-init-ignore'),
                contentPadding: EdgeInsets.zero,
                value: withIgnore,
                onChanged: (v) => setState(() => withIgnore = v ?? false),
                title: Text(tr('Criar o .gitignore proposto')),
                subtitle: Text(
                  proposedGitignore.split('\n').where((l) => l.isNotEmpty && !l.startsWith('#')).join('  '),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancelar'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Iniciar'))),
        ],
      ),
    ),
  );
  if (ok != true) return;
  final done = await git.init(withGitignore: withIgnore);
  ctl.log(
    done ? tr('Repositório git iniciado.') : tr('Não foi possível iniciar o repositório.'),
    done ? MsgKind.success : MsgKind.error,
  );
  await ctl.refreshGit();
}

/// Git ▸ Confio neste projeto…: diz porquê e, se o utilizador confirmar, liga o Git a este projeto.
Future<void> showTrustGitDialog(BuildContext context, StudioController ctl) async {
  final proj = ctl.project;
  if (proj == null || ctl.projectTrusted) return;
  final root = gitTrustRoot(proj.dir);
  final ok = await showIdeDialog<bool>(
    context,
    (c) => AlertDialog(
      key: const ValueKey('git-trust'),
      title: Text(tr('Confio neste projeto')),
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr(
              'Este projeto não foi criado aqui, por isso o Git e o Code Insight (e o depurador) estão desligados. '
              'A configuração de um projeto de fora pode pedir para correr programas: os do repositório git e os '
              'plugins do analisador do Dart (o analysis_options.yaml do projeto pode carregar plugins). Liga-os só '
              'se confias em quem te deu o projeto. A escolha fica nas tuas definições, não no projeto, e não é a do '
              'aviso de Executar.',
            )),
            const SizedBox(height: 8),
            // A pasta em que se confia: a do repositório que o git vai usar (pode estar acima do projeto).
            SelectableText(trf('Pasta: {0}', [root]), key: const ValueKey('git-trust-root')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancelar'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Confio neste projeto'))),
      ],
    ),
  );
  if (ok != true) return;
  await ctl.trustProject();
  ctl.log(tr('Git e Code Insight ligados neste projeto (de confiança).'), MsgKind.success);
}

/// Um diff a cores: linhas tiradas a vermelho, postas a verde, cabeçalhos a cinzento.
/// Quantas linhas de um diff se mostram (um diff enorme deixava a janela lenta).
const diffTextMaxLines = 5000;

class DiffText extends StatelessWidget {
  const DiffText(this.diff, {super.key});
  final String diff;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final base = TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: c.text);
    final all = diff.split('\n');
    final shown = all.length > diffTextMaxLines ? all.sublist(0, diffTextMaxLines) : all;
    final more = all.length - shown.length;
    return SelectableText.rich(
      TextSpan(
        children: [
          if (more > 0)
            TextSpan(
              text: '${trf('Diff grande: mostram-se as primeiras {0} linhas; {1} linha(s) a mais ficam de fora.', [diffTextMaxLines, more])}\n\n',
              style: base.copyWith(color: c.textMuted),
            ),
          for (final l in shown)
            TextSpan(
              text: '$l\n',
              style: l.startsWith('+') && !l.startsWith('+++')
                  ? base.copyWith(color: c.success)
                  : l.startsWith('-') && !l.startsWith('---')
                  ? base.copyWith(color: c.error)
                  : l.startsWith('@@') || l.startsWith('diff ')
                  ? base.copyWith(color: c.textMuted)
                  : base,
            ),
        ],
      ),
    );
  }
}
