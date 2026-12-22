import 'package:flutter/widgets.dart';

final _marques = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*');

/// « **gras** » et « *italique* » des données des fiches, mis en forme
/// (l'écran ne montre jamais les astérisques).
List<InlineSpan> misEnValeur(String texte) {
  final morceaux = <InlineSpan>[];
  var fin = 0;
  for (final m in _marques.allMatches(texte)) {
    if (m.start > fin) {
      morceaux.add(TextSpan(text: texte.substring(fin, m.start)));
    }
    morceaux.add(
      TextSpan(
        text: m[1] ?? m[2],
        style: m[1] != null
            ? const TextStyle(fontWeight: FontWeight.w600)
            : const TextStyle(fontStyle: FontStyle.italic),
      ),
    );
    fin = m.end;
  }
  if (fin < texte.length) morceaux.add(TextSpan(text: texte.substring(fin)));
  return morceaux;
}

/// Texte des fiches avec sa mise en valeur, au style [style].
class TexteMisEnValeur extends StatelessWidget {
  const TexteMisEnValeur(this.texte, {super.key, this.style});

  final String texte;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) =>
      Text.rich(TextSpan(children: misEnValeur(texte)), style: style);
}
