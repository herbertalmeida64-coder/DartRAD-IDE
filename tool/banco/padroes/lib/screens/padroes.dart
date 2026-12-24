// Padrões de ecrãs reais (duma app real), reduzidos e autónomos, para o banco de importação
// verificar que o código gerado compila: cartões com funções locais e widgets em variáveis,
// widgets privados com estado (molduras), List<Widget> body com slivers, Provider do próprio
// ecrã e abas. Não é uma app: é só material de teste.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class Study {
  Study(this.title, this.available, {this.description});
  final String title;
  final bool available;
  final String? description;
  Future<Uint8List?> cover() async => null;
}

class Member {
  Member(this.id, this.name, this.admin);
  final String id;
  final String name;
  bool admin;
}

class Notice {
  Notice(this.title, this.current);
  final String title;
  final bool current;
}

class NoticesModel extends ChangeNotifier {
  bool loading = false;
  String? error;
  List<Notice> notices = [Notice('Culto', true), Notice('Retiro', false)];
  Future<void> refresh() async => notifyListeners();
}

// ---------------------------------------------------------------- Estudos

class StudiesScreen extends StatelessWidget {
  const StudiesScreen({super.key, required this.studies});
  final List<Study> studies;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Estudos')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [for (final s in studies) _StudyTile(study: s, thumb: s.cover())],
      ),
    );
  }
}

class _StudyTile extends StatelessWidget {
  const _StudyTile({required this.study, required this.thumb});
  final Study study;
  final Future<Uint8List?>? thumb;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    Widget badge(IconData icon, String text, Color color) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [Icon(icon, size: 18, color: color), const SizedBox(width: 4), Text(text)],
        );
    final content = Padding(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        if (thumb != null)
          FutureBuilder<Uint8List?>(
            future: thumb,
            builder: (context, snap) {
              final bytes = snap.data;
              if (bytes == null) return const SizedBox.shrink();
              return Image.memory(bytes, width: 72, height: 72);
            },
          ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(study.title, style: theme.textTheme.titleMedium),
            if (study.description != null) Text(study.description!),
            study.available
                ? badge(Icons.check_circle_outline, 'Disponível', theme.colorScheme.primary)
                : badge(Icons.schedule, 'Em breve', muted),
          ]),
        ),
      ]),
    );
    return Card(child: InkWell(onTap: study.available ? () {} : null, child: content));
  }
}

// ---------------------------------------------------------------- Equipa

class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key});
  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  final List<Member> _members = [Member('1', 'Ana', true), Member('2', 'Rui', false)];

  Future<void> _reload() async => setState(() {});

  Future<void> _remove(Member m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remover'),
        content: Text('Remover ${m.name} da equipa?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remover'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _members.remove(m));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Equipa')),
      body: ListView(children: [
        _InviteForm(onInvited: _reload),
        for (final m in _members) _MemberCard(member: m, onChanged: _reload),
        TextButton(onPressed: () => _remove(_members.first), child: const Text('Remover o primeiro')),
      ]),
    );
  }
}

class _InviteForm extends StatefulWidget {
  const _InviteForm({required this.onInvited});
  final Future<void> Function() onInvited;
  @override
  State<_InviteForm> createState() => _InviteFormState();
}

class _InviteFormState extends State<_InviteForm> {
  final _email = TextEditingController();
  String? _error;
  bool _busy = false;

  Future<void> _submit() async {
    if (!_email.text.contains('@')) {
      setState(() => _error = 'Email inválido');
      return;
    }
    setState(() => _busy = true);
    await widget.onInvited();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = null;
    });
    _email.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const Text('Convidar alguém'),
      TextField(controller: _email, decoration: InputDecoration(labelText: 'Email', errorText: _error)),
      FilledButton(onPressed: _busy ? null : _submit, child: const Text('Enviar convite')),
    ]);
  }
}

class _MemberCard extends StatefulWidget {
  const _MemberCard({required this.member, required this.onChanged});
  final Member member;
  final Future<void> Function() onChanged;
  @override
  State<_MemberCard> createState() => _MemberCardState();
}

class _MemberCardState extends State<_MemberCard> {
  bool _busy = false;

  Future<void> _toggle(bool v) async {
    setState(() => _busy = true);
    widget.member.admin = v;
    await widget.onChanged();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(children: [
        Text(widget.member.name),
        SwitchListTile(
          title: const Text('Administrador'),
          value: widget.member.admin,
          onChanged: _busy ? null : _toggle,
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- Avisos

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<NoticesModel>();
    List<Widget> body;
    if (vm.loading) {
      body = const [SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))];
    } else if (vm.error != null) {
      body = [SliverToBoxAdapter(child: Text(vm.error!))];
    } else {
      final current = vm.notices.where((n) => n.current).toList();
      if (current.isEmpty) {
        body = const [SliverToBoxAdapter(child: Text('Sem avisos'))];
      } else {
        body = [
          SliverList.separated(
            itemCount: current.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => Text(current[i].title),
          ),
        ];
      }
    }
    return Scaffold(
      body: CustomScrollView(slivers: [const SliverAppBar(title: Text('Avisos')), ...body]),
    );
  }
}

// ---------------------------------------------------------------- Música

class _NowPlaying extends ChangeNotifier {
  String? key;
  void open(String k) {
    key = k;
    notifyListeners();
  }
}

class MusicScreen extends StatelessWidget {
  const MusicScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<_NowPlaying>(
      create: (_) => _NowPlaying(),
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Música'),
            bottom: const TabBar(tabs: [Tab(text: 'Esta semana'), Tab(text: 'Arquivo')]),
          ),
          body: const TabBarView(children: [_WeekTab(), _ArchiveTab()]),
        ),
      ),
    );
  }
}

class _WeekTab extends StatelessWidget {
  const _WeekTab();

  @override
  Widget build(BuildContext context) {
    final now = context.watch<_NowPlaying>();
    return Column(children: [
      Text(now.key ?? 'Nada a tocar'),
      TextButton(onPressed: () => context.read<_NowPlaying>().open('a'), child: const Text('Tocar A')),
    ]);
  }
}

class _ArchiveTab extends StatefulWidget {
  const _ArchiveTab();
  @override
  State<_ArchiveTab> createState() => _ArchiveTabState();
}

class _ArchiveTabState extends State<_ArchiveTab> {
  String? _open;

  @override
  Widget build(BuildContext context) {
    if (_open != null) {
      return Column(children: [
        TextButton(onPressed: () => setState(() => _open = null), child: const Text('Voltar')),
        Text(_open!),
      ]);
    }
    return Column(children: [
      for (final w in const ['Semana 1', 'Semana 2'])
        ListTile(title: Text(w), onTap: () => setState(() => _open = w)),
    ]);
  }
}
