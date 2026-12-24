"""Indexa bibliotecas do Jarvis com o rag.py dele (só o que mudou), mostrando o progresso.

Uso: python jarvis_indexar.py <pasta-gui-do-jarvis> "Flutter e Dart" ["DartRAD Studio" ...]
O perfil é o do IDE, passado em OPENJARVIS_HOME; sem ele o script falha fechado (lala-ide-1-3-3).
"""

from __future__ import annotations

import json
import os
import sys
import time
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
    gui = Path(sys.argv[1])
    sys.path.insert(0, str(gui))
    os.environ.setdefault("HF_HUB_OFFLINE", "1")
    import rag  # noqa: PLC0415

    projetos = json.loads((perfil / "projetos.json").read_text(encoding="utf-8")).get("projetos", [])
    ultimo = [0.0]

    def avisar(texto: str) -> None:
        if time.time() - ultimo[0] > 5:
            print(f"[{time.strftime('%H:%M:%S')}] {texto}", flush=True)
            ultimo[0] = time.time()

    for nome in sys.argv[2:]:
        p = next((x for x in projetos if x["nome"].lower() == nome.lower()), None)
        if p is None:
            print(f"Biblioteca desconhecida: {nome}", flush=True)
            continue
        print(f"=== {p['nome']} ({p['caminho']})", flush=True)
        r = rag.indexar(p, avisar)
        print(json.dumps(r, ensure_ascii=False), flush=True)
    print("FIM", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
