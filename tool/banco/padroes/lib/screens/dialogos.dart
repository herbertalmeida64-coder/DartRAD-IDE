// Casos reduzidos dos diálogos escritos como um widget próprio: o `build` devolve um AlertDialog
// (ou um Dialog) e quem o quer abrir faz `showDialog(builder: (_) => const O()))`. Passam a um
// formulário em modo de diálogo (DialogAutoHeight): o título no Caption, o conteúdo num painel
// alClient e os botões numa linha alBottom encostada ao fim. Abre-se com `showModal()`, que
// devolve o que o `close(valor)` recebeu (onde estava `Navigator.pop(context, valor)`).
//
// 1: título, texto e dois botões que devolvem false e true.
// 2: com estado: um campo, uma validação e o título a depender de um parâmetro; a largura vem
//    do SizedBox à volta do conteúdo.
// 3: Dialog(child: …), sem título nem linha de botões.
// 4: os botões ao centro (actionsAlignment).
// 5 a 7: o que o modo de diálogo não cobre e fica como estava: um ícone por cima do título, um
//    título que não é texto e `scrollable: true`.
import 'package:flutter/material.dart';

/// 1. "Tem a certeza?" como um widget: devolve true ou false a quem o abriu.
class ConfirmDeleteDialog extends StatelessWidget {
  const ConfirmDeleteDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Apagar conta?'),
      content: const Text('Não se pode desfazer.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Apagar')),
      ],
    );
  }
}

/// 2. Um nome para escrever. Vazio não se guarda (aparece o erro); com texto, devolve-o.
class RenameDialog extends StatefulWidget {
  const RenameDialog({super.key, required this.isNew});

  final bool isNew;

  @override
  State<RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<RenameDialog> {
  final _name = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final text = _name.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Escreve um nome.');
      return;
    }
    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.isNew ? 'Novo nome' : 'Mudar o nome'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nome'),
            ),
            if (_error != null) Text(_error!),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Desistir')),
        FilledButton(onPressed: _save, child: const Text('Guardar')),
      ],
    );
  }
}

/// 3. Um Dialog simples: o conteúdo traz as suas margens e o botão está lá dentro.
class AboutBoxDialog extends StatelessWidget {
  const AboutBoxDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Sobre a aplicação'),
            const SizedBox(height: 12),
            const Text('Versão 1.0, feita à mão.'),
            const SizedBox(height: 12),
            TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Fechar')),
          ],
        ),
      ),
    );
  }
}

/// 4. Só um botão, ao centro.
class NoticeDialog extends StatelessWidget {
  const NoticeDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Aviso'),
      content: const Text('A cópia de segurança acabou.'),
      actionsAlignment: MainAxisAlignment.center,
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Percebi'))],
    );
  }
}

/// 5. Um ícone por cima do título: o modo de diálogo não o tem.
class IconDialog extends StatelessWidget {
  const IconDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Icons.warning_amber),
      title: const Text('Bateria fraca'),
      content: const Text('Liga o carregador.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Está bem'))],
    );
  }
}

/// 6. O título não é um texto.
class RowTitleDialog extends StatelessWidget {
  const RowTitleDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(children: [Icon(Icons.star), SizedBox(width: 8), Text('Favoritos')]),
      content: const Text('Guardado nos favoritos.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Ver'))],
    );
  }
}

/// 7. `scrollable: true` (o título e o conteúdo rolam juntos).
class ScrollableDialog extends StatelessWidget {
  const ScrollableDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Termos'),
      content: const Text('Um texto comprido que rola com o título.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Aceito'))],
    );
  }
}
