"""Pesquisa nas bibliotecas RAG do Jarvis (usa o rag.py do Jarvis, sem o alterar).

Uso (o DartRAD Studio chama isto com o Python do ambiente do Jarvis):
    python jarvis_biblioteca.py <pasta-gui-do-jarvis>
e manda pelo stdin: {"consulta": "...", "bibliotecas": ["Flutter e Dart"], "quantos": 5}
ou {"listar": true} para saber que bibliotecas existem.
Responde em JSON pelo stdout. Nada sai do PC: o rag.py só fala com o Ollama local.
O perfil é o do IDE, passado em OPENJARVIS_HOME; sem ele o script falha fechado (lala-ide-1-3-3).
"""

from __future__ import annotations

import io
import json
import os
import sys
from contextlib import redirect_stdout
from pathlib import Path


def perfil_do_ide() -> Path:
    """O perfil que o IDE passa em OPENJARVIS_HOME (o perfil próprio do IDE, %LOCALAPPDATA%\\DartRAD\\lala).

    Falha fechado (lala-ide-1-3-3, condição da Segurança): sem ele, relativo, de rede ou inexistente, sai com erro
    antes de ler qualquer coisa. Nunca se cai no ~/.openjarvis do LaLa completo (memória e projetos do utilizador).
    """
    valor = os.environ.get("OPENJARVIS_HOME", "").strip()
    perfil = Path(valor)
    if not valor or valor.startswith(("\\\\", "//")) or not perfil.is_absolute() or not perfil.is_dir():
        raise SystemExit("ERRO: falta o perfil do LaLa do IDE (OPENJARVIS_HOME absoluto, local e já existente); "
                         "nada foi lido.")
    # Nunca o ~/.openjarvis do LaLa completo nem uma pasta dentro dele, escrito de qualquer forma (resolve() expande
    # os nomes curtos 8.3 e segue as junções).
    casa = os.environ.get("USERPROFILE") or os.environ.get("HOME") or ""
    if casa:
        pessoal = Path(casa, ".openjarvis").resolve()
        real = perfil.resolve()
        if real == pessoal or pessoal in real.parents:
            raise SystemExit("ERRO: o perfil do LaLa do IDE nunca é o ~/.openjarvis do LaLa completo; nada foi lido.")
    return perfil


def main() -> int:
    perfil = perfil_do_ide()
    # Sem argumento: a variável DARTRAD_LALA_GUI, ou a pasta gui ao lado deste guião (nunca um caminho absoluto).
    if len(sys.argv) > 1:
        gui = Path(sys.argv[1])
    elif os.environ.get("DARTRAD_LALA_GUI"):
        gui = Path(os.environ["DARTRAD_LALA_GUI"])
    else:
        gui = Path(__file__).resolve().parent / "gui"
    sys.path.insert(0, str(gui))
    os.environ.setdefault("HF_HUB_OFFLINE", "1")
    pedido = json.loads(sys.stdin.buffer.read().decode("utf-8-sig") or "{}")
    with redirect_stdout(io.StringIO()):  # o rag.py e a oficina podem escrever avisos
        import rag  # noqa: PLC0415

    try:
        projetos = json.loads((perfil / "projetos.json").read_text(encoding="utf-8")).get("projetos", [])
    except (OSError, ValueError):
        projetos = []

    if pedido.get("listar"):
        saida = [{"nome": p["nome"], "caminho": p["caminho"], "indexado": rag.existe(p)} for p in projetos]
        sys.stdout.buffer.write(json.dumps(saida, ensure_ascii=False).encode("utf-8"))
        return 0

    consulta = str(pedido.get("consulta", "")).strip()
    quantos = max(1, min(12, int(pedido.get("quantos", 5))))
    pedidas = [str(n).lower() for n in pedido.get("bibliotecas", [])]
    achados = []
    for p in projetos:
        if p["nome"].lower() not in pedidas or not rag.existe(p):
            continue
        with redirect_stdout(io.StringIO()):
            trechos = rag.buscar(p, consulta, quantos)
        for t in trechos:
            achados.append({
                "biblioteca": p["nome"],
                "arquivo": t["rel"],
                "local": rag.local(t),
                "nota": t["nota"],
                "texto": t["texto"][:2400],
            })
    achados.sort(key=lambda t: -t["nota"])
    sys.stdout.buffer.write(json.dumps(achados[:quantos], ensure_ascii=False).encode("utf-8"))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
