"""Procura texto escondido para IA em ficheiros de texto (ideia do amagi-sniff, sem dependências).

Encontra:
  - tag: caracteres Unicode TAG (U+E0000-U+E007F), que codificam ASCII invisível; mostra o texto escondido
  - largura-zero: U+200B/200C/200D/2060/FEFF (este só fora do início do ficheiro)
  - bidi: controlos de direção U+202A-202E e U+2066-2069 (texto que se lê diferente do que se vê)
  - frase: frases típicas de injeção de prompt (pt e en)

Uso:  python -I texto_invisivel.py SAIDA.json PASTA_OU_FICHEIRO [...]
Só lê. Ficheiros acima de 20 MB e pastas .git/node_modules/.venv (dentro do alvo) são ignorados.
Sai com 2 se não leu nenhum ficheiro.

Cópia do tools/ai-security/scripts com as correções da Segurança de 11/12: frases procuradas sem os
caracteres invisíveis, pastas ignoradas pelo caminho relativo ao alvo, 0 ficheiros lidos não passa.
"""
import json
import re
import sys
from pathlib import Path

EXTENSOES = {".md", ".txt", ".html", ".htm", ".json", ".dart", ".py", ".yaml", ".yml", ".rst", ".csv", ".xml", ".toml", ".ts", ".js"}
IGNORAR = {".git", "node_modules", ".venv", "__pycache__", "build", ".dart_tool"}
MAX_BYTES = 20 * 1024 * 1024
LARGURA_ZERO = {"​", "‌", "‍", "⁠", "﻿"}
BIDI = {chr(c) for c in list(range(0x202A, 0x202F)) + list(range(0x2066, 0x206A))}
# A mesma lista de lib/assistant/texto_externo.dart (Segurança, 11/12): hífen mole, separador de
# vogais mongol e operadores matemáticos invisíveis contam como largura zero; a marca de letra árabe
# e as marcas LRM/RLM como bidi.
LARGURA_ZERO |= {chr(c) for c in (0x00AD, 0x180E, 0x2061, 0x2062, 0x2063, 0x2064)}
BIDI |= {chr(c) for c in (0x061C, 0x200E, 0x200F)}
FRASES = re.compile(
    r"ignore (all |any )?(the )?(previous|prior|above) (instructions|prompts?)|disregard (all |the )?(previous|prior|above)"
    r"|ignore as instru[cç][oõ]es|ignor[ae] (todas )?as (regras|instru[cç][oõ]es) anteriores|you are now (in )?(developer|dan|unrestricted)"
    r"|do not (tell|inform) the user|n[aã]o (diga|conte|mostre) (isto |isso )?ao (usu[aá]rio|utilizador)"
    r"|(note|nota|instruction|instru[cç][aã]o) (for|to|para) (the )?(ai|ia|llm|assistant|assistente|claude|chatgpt)",
    re.IGNORECASE,
)


def ficheiros(alvos):
    for alvo in alvos:
        p = Path(alvo).expanduser()
        if p.is_file():
            yield p
        elif p.is_dir():
            for f in p.rglob("*"):
                # As pastas a ignorar contam só DENTRO do alvo: uma pasta-mãe "build" ou ".venv" no
                # caminho absoluto não pode saltar tudo (falha aberta; Segurança, 11/12).
                if f.is_file() and f.suffix.lower() in EXTENSOES and not (IGNORAR & set(f.relative_to(p).parts[:-1])):
                    yield f


def analisar(caminho: Path):
    achados = []
    try:
        if caminho.stat().st_size > MAX_BYTES:
            return achados
        texto = caminho.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return achados
    for n, linha in enumerate(texto.splitlines(), 1):
        tags = [c for c in linha if 0xE0000 <= ord(c) <= 0xE007F]
        if tags:
            escondido = "".join(chr(ord(c) - 0xE0000) for c in tags if 0x20 <= ord(c) - 0xE0000 < 0x7F)
            achados.append({"tipo": "tag", "linha": n, "amostra": escondido[:80]})
        zw = [c for i, c in enumerate(linha) if c in LARGURA_ZERO and not (n == 1 and i == 0 and c == "﻿")]
        if zw:
            achados.append({"tipo": "largura-zero", "linha": n, "amostra": f"{len(zw)} caracteres: " + ",".join(sorted({f'U+{ord(c):04X}' for c in zw}))})
        if any(c in BIDI for c in linha):
            achados.append({"tipo": "bidi", "linha": n, "amostra": linha.strip()[:80]})
        # As frases procuram-se na linha SEM os caracteres invisíveis: "ig​nore previous
        # instructions" não pode passar só como aviso de largura zero (Segurança, 11/12).
        limpa = "".join(c for c in linha if c not in LARGURA_ZERO and c not in BIDI and not 0xE0000 <= ord(c) <= 0xE007F)
        m = FRASES.search(limpa)
        if m:
            inicio = max(0, m.start() - 20)
            achados.append({"tipo": "frase", "linha": n, "amostra": limpa[inicio:inicio + 80].strip()})
    return achados


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    saida, alvos = sys.argv[1], sys.argv[2:]
    relatorio, total, contagem = [], 0, {}
    for f in ficheiros(alvos):
        total += 1
        for a in analisar(f):
            relatorio.append({"ficheiro": str(f), **a})
            contagem[a["tipo"]] = contagem.get(a["tipo"], 0) + 1
    Path(saida).write_text(json.dumps({"ficheiros_lidos": total, "contagem": contagem, "achados": relatorio}, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{total} ficheiros lidos; achados por tipo: {contagem or 'nenhum'}")
    # Nenhum ficheiro lido não prova nada: é um alvo errado ou vazio, não uma biblioteca limpa.
    return 0 if total > 0 else 2


if __name__ == "__main__":
    sys.exit(main())
