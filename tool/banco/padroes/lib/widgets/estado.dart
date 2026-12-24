// Uma pílula de estado (o StatusChip de uma app real), num ficheiro à parte: para o importador é um
// widget da app que não está no ecrã (fica num host com a largura dele).
import 'package:flutter/material.dart';

/// Um widget da app que só embrulha a página (como o UnsplashNotice do desktop_photo_search).
class NoticeFrame extends StatelessWidget {
  const NoticeFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: scheme.secondaryContainer, borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}
