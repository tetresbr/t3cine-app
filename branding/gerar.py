"""Gera as imagens da marca t3cine (ícone, banner da TV, arranque, logótipo). Corre com Pillow."""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

FONTE = str(Path.home() / ".local/share/fonts/Inter/InterVariable.ttf")
AMBAR, FUNDO, CINZA = (245, 184, 65), (13, 14, 18), (150, 150, 158)
OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "out")  # 2.º argumento --instalar: põe na app
OUT.mkdir(parents=True, exist_ok=True)


def fonte(tam, peso=800):
    f = ImageFont.truetype(FONTE, tam)
    eixos = f.get_variation_axes()                     # Inter 4: opsz, wght
    f.set_variation_by_axes([peso if a["name"] in (b"Weight", "Weight") else min(max(32, a["minimum"]), a["maximum"])
                             for a in eixos])
    return f


def centro(d, xy, txt, f, cor):
    d.text(xy, txt, font=f, fill=cor, anchor="mm")


def icone(n=1024, fundo=True, escala=1.0):
    im = Image.new("RGBA", (n, n), FUNDO + (255,) if fundo else (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    centro(d, (n / 2, n * 0.47), "t3", fonte(int(n * 0.5 * escala)), AMBAR)
    w = int(n * 0.30 * escala)
    y = int(n * (0.47 + 0.24 * escala))
    d.rounded_rectangle((n / 2 - w / 2, y, n / 2 + w / 2, y + max(4, n // 48)), radius=n // 96, fill=AMBAR)
    return im


def palavra(w, h, tam, sub=None):
    im = Image.new("RGBA", (w, h), FUNDO + (255,))
    d = ImageDraw.Draw(im)
    centro(d, (w / 2, h * (0.44 if sub else 0.5)), "t3cine", fonte(tam), AMBAR)
    if sub:
        centro(d, (w / 2, h * 0.70), sub, fonte(int(tam * 0.22), 500), CINZA)
    return im


def logo_texto():
    f = fonte(200)
    im = Image.new("RGBA", (1179, 266), (0, 0, 0, 0))
    centro(ImageDraw.Draw(im), (1179 / 2, 133), "t3cine", f, AMBAR)
    return im


icone().save(OUT / "icone.png")
icone(1024, fundo=False, escala=0.62).save(OUT / "icone_frente.png")      # adaptativo: zona segura 66 %
Image.new("RGBA", (1024, 1024), FUNDO + (255,)).save(OUT / "icone_fundo.png")
palavra(320, 180, 70, "séries e filmes").save(OUT / "banner_tv.png")
palavra(1920, 1080, 260, "séries e filmes").convert("RGB").save(OUT / "arranque.png")
logo_texto().save(OUT / "logo_e_texto.png")
icone(512, fundo=False).save(OUT / "logo.png")
print("ok", OUT)


def svg_t3(caminho: Path):
    """Logótipo "t3" em SVG com os contornos da letra (sem depender de fontes no telemóvel)."""
    from fontTools.pens.svgPathPen import SVGPathPen
    from fontTools.ttLib import TTFont
    from fontTools.varLib.instancer import instantiateVariableFont

    f = instantiateVariableFont(TTFont(FONTE), {"wght": 800, "opsz": 32})
    cmap, gs = f.getBestCmap(), f.getGlyphSet()
    upm, x, paths = f["head"].unitsPerEm, 0, []
    for ch in "t3":
        g = cmap[ord(ch)]
        pen = SVGPathPen(gs)
        gs[g].draw(pen)
        paths.append(f'<path transform="translate({x} 0)" d="{pen.getCommands()}"/>')
        x += gs[g].width
    asc = f["hhea"].ascent
    largura, alto = x, int(asc * 0.78)
    esc = 760 / max(largura, alto)
    tx, ty = (1024 - largura * esc) / 2, (1024 + alto * esc) / 2 - 40
    caminho.write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n'
        '<svg version="1.1" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">\n'
        f'  <g fill="#F5B841" transform="translate({tx:.1f} {ty:.1f}) scale({esc:.4f} {-esc:.4f})">\n    '
        + "\n    ".join(paths) + "\n  </g>\n"
        f'  <rect x="{512 - 150}" y="{ty + 70:.0f}" width="300" height="22" rx="11" fill="#F5B841"/>\n</svg>\n',
        encoding="utf-8")


def instalar(raiz: Path):
    """Põe as imagens nos sítios onde o Moonfin as procura (mesmos nomes)."""
    res = raiz / "android/app/src/main/res"
    for pasta, n in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
        icone(1024).resize((n, n), Image.LANCZOS).save(res / f"mipmap-{pasta}/ic_launcher.png")
        k = n * 108 // 48
        icone(1024, fundo=False, escala=0.62).resize((k, k), Image.LANCZOS).save(res / f"mipmap-{pasta}/ic_launcher_foreground.png")
    mono = icone(1024, fundo=False, escala=0.62)
    branco = Image.new("RGBA", mono.size, (255, 255, 255, 0))
    branco.putalpha(mono.getchannel("A"))
    branco.resize((432, 432), Image.LANCZOS).save(res / "mipmap-xxxhdpi/ic_launcher_monochrome.png")
    (res / "values/ic_launcher_background.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">#0D0E12</color>\n</resources>\n')
    palavra(320, 180, 70, "séries e filmes").convert("RGB").save(res / "drawable-nodpi/moonfin_tv_banner.png")
    a = raiz / "assets"
    palavra(1920, 1080, 260, "séries e filmes").convert("RGB").save(a / "images/splash.png")
    logo_texto().save(a / "images/logo_and_text.png")
    icone(512, fundo=False).save(a / "icons/moonfin.png")
    svg_t3(a / "icons/moonfin_logo.svg")
    w = raiz / "web"
    icone(1024).resize((32, 32), Image.LANCZOS).save(w / "favicon.png")
    for n in (192, 512):
        icone(1024).resize((n, n), Image.LANCZOS).save(w / f"icons/Icon-{n}.png")
        icone(1024, escala=0.8).resize((n, n), Image.LANCZOS).save(w / f"icons/Icon-maskable-{n}.png")


if len(sys.argv) > 2 and sys.argv[2] == "--instalar":
    instalar(Path(__file__).resolve().parent.parent)
    print("instalado")
