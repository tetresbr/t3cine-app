"""t3cine: tira "Seerr"/"Moonfin"/"Moonbase" dos textos que a pessoa vê (en, pt).

Corre de novo depois de juntar uma versão nova do Moonfin e depois `flutter gen-l10n`.
Só mexe nos valores (nunca nas descrições @...). Idempotente.
"""
import json
import re
import sys
from collections import OrderedDict
from pathlib import Path

L10N = Path(__file__).resolve().parent.parent / "lib/l10n"
CODIGO = "https://github.com/tetresbr/t3cine-app"
# o texto descreve a pasta real Downloads/Moonfin: não mentir
NAO_MEXER = {"downloadsVisibleToOtherApps", "saveToDownloadsFolderDescription"}
FIXOS_PT = {"seerr": "Descobrir", "appTitle": "t3cine", "sourceCodeUrl": CODIGO}
FIXOS_EN = {"seerr": "Discover", "appTitle": "t3cine", "sourceCodeUrl": CODIGO}

SEERR = r"(?:Jellyseerr|Overseerr|Seerr)"
PT = [
    (rf"\bdo {SEERR}\b", "dos pedidos"), (rf"\bno {SEERR}\b", "nos pedidos"),
    (rf"\bao {SEERR}\b", "aos pedidos"), (rf"\bpelo {SEERR}\b", "pelos pedidos"),
    (rf"\bO {SEERR}\b", "Os pedidos"), (rf"\bo {SEERR}\b", "os pedidos"),
    (rf"\b{SEERR}\b", "pedidos"),
    (r"\bdo Moonfin\b", "da t3cine"), (r"\bno Moonfin\b", "na t3cine"), (r"\bao Moonfin\b", "à t3cine"),
    (r"\bpelo Moonfin\b", "pela t3cine"), (r"\bO Moonfin\b", "A t3cine"), (r"\bo Moonfin\b", "a t3cine"),
    (r"\bMoonfin\b", "t3cine"),
    (r"\bdo Moonbase\b", "do servidor"), (r"\bno Moonbase\b", "no servidor"), (r"\bo Moonbase\b", "o servidor"),
    (r"\bMoonbase\b", "servidor t3cine"),
]
EN = [
    (rf"\bthe {SEERR}\b", "requests"), (rf"\b{SEERR}\b", "Requests"),
    (r"\bMoonfin\b", "t3cine"),
    (r"\bthe Moonbase\b", "the server"), (r"\bMoonbase\b", "t3cine server"),
]


def trocar(valor: str, regras) -> str:
    for a, b in regras:
        valor = re.sub(a, b, valor)
    return re.sub(r"\bpedidos pedidos\b", "pedidos", valor)


def tratar(nome: str, regras, fixos) -> int:
    p = L10N / nome
    d = json.loads(p.read_text(encoding="utf-8"), object_pairs_hook=OrderedDict)
    n = 0
    for k, v in list(d.items()):
        if k.startswith("@") or not isinstance(v, str) or k in NAO_MEXER:
            continue
        novo = fixos.get(k, trocar(v, regras))
        if novo != v:
            d[k], n = novo, n + 1
    p.write_text(json.dumps(d, ensure_ascii=False, indent=4) + "\n", encoding="utf-8")
    return n


if __name__ == "__main__":
    for f in ("app_en.arb", "app_en_GB.arb"):
        print(f, tratar(f, EN, FIXOS_EN))
    for f in ("app_pt.arb", "app_pt_PT.arb", "app_pt_BR.arb"):
        print(f, tratar(f, PT, FIXOS_PT))
    sys.exit(0)
