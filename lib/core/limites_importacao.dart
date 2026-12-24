// Os limites da análise dos widgets que não são construtores literais (a P2 do parecer de 08/12,
// ponto 4.5): variáveis atribuídas em ramos, métodos locais, spreads, if e for em coleções. São
// parâmetros de engenharia, não limites do Dart nem do Analyzer: os valores iniciais do parecer, a
// ajustar depois de medir. Num caso que passa um destes limites, o widget fica num host, com o porquê.

/// Quantos métodos se expandem uns dentro dos outros (`fazItem` que chama `fazLinha`…).
const maxMethodInlineDepth = 8;

/// Quantas expressões se analisam num ecrã, no máximo.
const maxExpressionsPerScreen = 10000;

/// Quantas alternativas uma expressão pode ter (os ramos de ifs e ternários encadeados).
const maxSymbolicAlternatives = 16;

/// Quantas voltas o ponto fixo dá num ciclo antes de desistir.
const maxFixpointIterations = 8;

/// Quantas instâncias de uma coleção se mostram na pré-visualização do modelo repetível.
const maxPreviewInstances = 50;

/// Uma recursão sem prova de que termina nunca se expande (o método fica no código).
const expandUnprovenRecursion = false;
