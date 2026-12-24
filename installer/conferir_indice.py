"""Confere que os indices das bibliotecas do LaLa estao completos (m3-lancamento-21).

Uso: python -I conferir_indice.py <indice.sqlite> [...]

O rag.py do LaLa engole um erro do Ollama a meio: os trechos que faltam ficam sem vetor e o indexador sai com 0.
No PC de quem usa, isso serve (a pesquisa fica so por palavras); num setup, nao. Aqui exige-se, em cada indice:
pelo menos um trecho, um vetor em cada trecho, um so modelo e vetores todos do mesmo tamanho.
Codigos: 0 completos, 3 algum incompleto, 2 nao se conseguiu ler (ou nenhum indice dado). So le.
Texto em ASCII: a saida vai para a consola na pagina de codigo do sistema.
"""

from __future__ import annotations

import sqlite3
import sys
from pathlib import Path


def conferir(ficheiro: Path) -> tuple[bool, str]:
    db = sqlite3.connect(ficheiro.resolve().as_uri() + "?mode=ro", uri=True, timeout=10)
    try:
        total, com_vetor, modelos, tamanhos = db.execute(
            "SELECT COUNT(*), COUNT(CASE WHEN LENGTH(vetor) > 0 THEN 1 END), "
            "COUNT(DISTINCT modelo), COUNT(DISTINCT LENGTH(vetor)) FROM trechos"
        ).fetchone()
    finally:
        db.close()
    completo = total > 0 and com_vetor == total and modelos == 1 and tamanhos == 1
    return completo, f"{com_vetor} de {total} trechos com vetor, {modelos} modelo(s), {tamanhos} tamanho(s)"


def main(argumentos: list[str]) -> int:
    if not argumentos:
        print("Indice: falta dizer que ficheiros conferir.")
        return 2
    codigo = 0
    for nome in argumentos:
        ficheiro = Path(nome)
        if not ficheiro.is_file():
            print(f"Indice: nao existe {ascii(nome)}.")
            return 2
        try:
            completo, texto = conferir(ficheiro)
        except sqlite3.Error as exc:
            print(f"Indice: nao consegui ler {ascii(ficheiro.name)} ({type(exc).__name__}).")
            return 2
        print(f"Indice {ascii(ficheiro.name)}: {texto}: {'completo' if completo else 'INCOMPLETO'}")
        if not completo:
            codigo = 3
    return codigo


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
