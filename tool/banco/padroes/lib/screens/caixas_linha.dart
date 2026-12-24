// Casos reduzidos das linhas com uma caixa: CheckboxListTile e SwitchListTile.
//
// Achados de uma app real (ecrã da Equipe): um CheckboxListTile com `title:` e `subtitle:` saía uma
// TCheckBox só com o título (a explicação desaparecia sem aviso), e um CheckboxListTile só com
// título saía com 40 de altura em vez dos 56 da linha.
//
// 1: título e explicação (que muda de linha num ecrã estreito); tocar na linha marca a caixa.
// 2: um SwitchListTile com explicação e um ícone ao lado (`secondary:`).
// 3: só com título: a altura da linha.
import 'package:flutter/material.dart';

/// 1. Título e explicação por baixo.
class RoleTilesScreen extends StatefulWidget {
  const RoleTilesScreen({super.key});

  @override
  State<RoleTilesScreen> createState() => _RoleTilesScreenState();
}

class _RoleTilesScreenState extends State<RoleTilesScreen> {
  bool _leader = false;
  bool _editor = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Papéis')),
      body: ListView(
        children: [
          const Text('Papéis iniciais'),
          CheckboxListTile(
            value: _leader,
            onChanged: (v) => setState(() => _leader = v ?? false),
            title: const Text('Líder'),
            subtitle: const Text('Pode criar estudos, marcar encontros e ver os pedidos do grupo todo.'),
          ),
          CheckboxListTile(
            value: _editor,
            onChanged: (v) => setState(() => _editor = v ?? false),
            title: const Text('Editor'),
            subtitle: const Text('Escreve avisos.'),
          ),
          Text(_leader ? 'Com líder' : 'Sem líder'),
          Text(_editor ? 'Com editor' : 'Sem editor'),
        ],
      ),
    );
  }
}

/// 2. Um interruptor com explicação e um ícone ao lado.
class AlertTilesScreen extends StatefulWidget {
  const AlertTilesScreen({super.key});

  @override
  State<AlertTilesScreen> createState() => _AlertTilesScreenState();
}

class _AlertTilesScreenState extends State<AlertTilesScreen> {
  bool _alerts = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alertas')),
      body: ListView(
        children: [
          SwitchListTile(
            value: _alerts,
            onChanged: (v) => setState(() => _alerts = v),
            secondary: const Icon(Icons.notifications),
            title: const Text('Avisos novos'),
            subtitle: const Text('Recebe um alerta por cada aviso.'),
          ),
          Text(_alerts ? 'Alertas ligados' : 'Alertas desligados'),
        ],
      ),
    );
  }
}

/// 3. Só com título: cada linha tem a altura de um ListTile.
class MemberTilesScreen extends StatefulWidget {
  const MemberTilesScreen({super.key});

  @override
  State<MemberTilesScreen> createState() => _MemberTilesScreenState();
}

class _MemberTilesScreenState extends State<MemberTilesScreen> {
  bool _ana = true;
  bool _rui = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Membros')),
      body: ListView(
        children: [
          CheckboxListTile(value: _ana, onChanged: (v) => setState(() => _ana = v ?? false), title: const Text('Ana')),
          CheckboxListTile(value: _rui, onChanged: (v) => setState(() => _rui = v ?? false), title: const Text('Rui')),
          Text(_rui ? 'Rui marcado' : 'Rui por marcar'),
        ],
      ),
    );
  }
}
