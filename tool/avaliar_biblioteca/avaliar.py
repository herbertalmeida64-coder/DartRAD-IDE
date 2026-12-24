"""Mede a pesquisa do Jarvis na biblioteca "DartRAD IDE": acerto nos 3 primeiros (hit@3)
e MRR, separados por palavras (BM25), significado (vetores) e fusão.

Uso (com o Python do ambiente do Jarvis):
    python avaliar.py <pasta-gui-do-jarvis> <perguntas.json> [--perfil <OPENJARVIS_HOME>] [--raiz <pasta da biblioteca>]

Sem --perfil usa o ~/.openjarvis. Com --raiz, a biblioteca é usada a partir dessa pasta (útil
para medir a biblioteca montada em installer/biblioteca/dartrad com o perfil de lá).
Só lê: não indexa nem altera nada.
"""

from __future__ import annotations

import argparse
import io
import json
import os
import sys
from contextlib import redirect_stdout
from pathlib import Path


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("gui")
    ap.add_argument("perguntas")
    ap.add_argument("--perfil")
    ap.add_argument("--raiz")
    ap.add_argument("-k", type=int, default=3)
    a = ap.parse_args()
    if a.perfil:
        os.environ["OPENJARVIS_HOME"] = a.perfil
    os.environ.setdefault("HF_HUB_OFFLINE", "1")
    sys.path.insert(0, a.gui)
    with redirect_stdout(io.StringIO()):
        import rag  # noqa: PLC0415

    dados = json.loads(Path(a.perguntas).read_text(encoding="utf-8"))
    perfil = Path(os.environ.get("OPENJARVIS_HOME") or (Path.home() / ".openjarvis"))
    projetos = json.loads((perfil / "projetos.json").read_text(encoding="utf-8")).get("projetos", [])
    proj = next(p for p in projetos if p["nome"] == dados["biblioteca"])
    if a.raiz:
        proj = {**proj, "caminho": a.raiz}

    modos = ["palavras", "significado", "auto"]
    total = {m: {"hit": 0, "mrr": 0.0} for m in modos}
    falhas: dict[str, list[str]] = {m: [] for m in modos}
    for q in dados["perguntas"]:
        esperado = set(q["esperado"])
        for m in modos:
            r = rag.buscar(proj, q["pergunta"], quantos=10, modo=m)
            ficheiros = []
            for t in r:
                if t["rel"] not in ficheiros:
                    ficheiros.append(t["rel"])
            pos = next((i for i, f in enumerate(ficheiros) if f in esperado), None)
            if pos is not None and pos < a.k:
                total[m]["hit"] += 1
            else:
                falhas[m].append(f"{q['pergunta']}  →  {ficheiros[:3]}")
            if pos is not None:
                total[m]["mrr"] += 1 / (pos + 1)
    n = len(dados["perguntas"])
    print(f"{n} perguntas, biblioteca {dados['biblioteca']} ({proj['caminho']})")
    for m in modos:
        nome = "fusão" if m == "auto" else m
        print(f"  {nome:12} hit@{a.k} = {total[m]['hit'] / n:.0%}   MRR = {total[m]['mrr'] / n:.3f}")
    print("\nFalhas na fusão:")
    for f in falhas["auto"]:
        print("  -", f)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
