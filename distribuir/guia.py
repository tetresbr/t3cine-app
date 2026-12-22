#!/usr/bin/env python3
"""Gera distribuir/guia-instalacao.pdf: como instalar a t3cine (TV e telemóvel).

Precisa de fpdf2 e qrcode[pil]. Uso: python distribuir/guia.py [código Downloader]
"""
import sys
import tempfile
from pathlib import Path

import qrcode
from fpdf import FPDF

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parent
CODIGO = sys.argv[1] if len(sys.argv) > 1 else (AQUI / "codigo-downloader").read_text().strip()
PAGINA = "t3cine.duckdns.org/app"
ICONE = RAIZ / "android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png"
FONTES = Path("/usr/share/fonts/dejavu-sans-fonts")

AMBAR = (245, 184, 65)
ESCURO = (13, 14, 18)
CINZA = (90, 90, 96)


class Guia(FPDF):
    def header(self):
        self.set_fill_color(*ESCURO)
        self.rect(0, 0, 210, 26, "F")
        if ICONE.exists():
            self.image(str(ICONE), 12, 5, 16, 16)
        self.set_xy(32, 7)
        self.set_text_color(*AMBAR)
        self.set_font("D", "B", 20)
        self.cell(0, 8, "t3cine")
        self.set_xy(32, 15)
        self.set_text_color(220, 220, 225)
        self.set_font("D", "", 10)
        self.cell(0, 5, "Como instalar a app")
        self.set_y(34)

    def footer(self):
        self.set_y(-14)
        self.set_font("D", "", 8)
        self.set_text_color(*CINZA)
        self.cell(0, 6, f"Código Downloader {CODIGO}  ·  {PAGINA}  ·  página {self.page_no()}", align="C")

    # blocos ---------------------------------------------------------------
    def titulo(self, t):
        self.ln(2)
        self.set_text_color(*ESCURO)
        self.set_font("D", "B", 15)
        self.cell(0, 9, t, new_x="LMARGIN", new_y="NEXT")
        self.set_draw_color(*AMBAR)
        self.set_line_width(0.8)
        self.line(self.l_margin, self.get_y(), self.l_margin + 30, self.get_y())
        self.ln(4)

    def texto(self, t, tam=11):
        self.set_text_color(30, 30, 35)
        self.set_font("D", "", tam)
        self.multi_cell(0, 6, t, markdown=True, new_x="LMARGIN", new_y="NEXT")
        self.ln(1)

    def passos(self, itens):
        for n, t in enumerate(itens, 1):
            y = self.get_y()
            self.set_fill_color(*AMBAR)
            self.ellipse(self.l_margin, y + 0.5, 7, 7, "F")
            self.set_xy(self.l_margin, y + 0.9)
            self.set_text_color(*ESCURO)
            self.set_font("D", "B", 10)
            self.cell(7, 6, str(n), align="C")
            self.set_xy(self.l_margin + 10, y)
            self.set_text_color(30, 30, 35)
            self.set_font("D", "", 11)
            self.multi_cell(0, 6, t, markdown=True, new_x="LMARGIN", new_y="NEXT")
            self.ln(2)

    def destaque(self, t):
        self.set_fill_color(253, 244, 222)
        self.set_draw_color(*AMBAR)
        self.set_text_color(60, 45, 10)
        self.set_font("D", "", 10.5)
        self.multi_cell(0, 6, t, border=1, fill=True, padding=3, markdown=True,
                        new_x="LMARGIN", new_y="NEXT")
        self.ln(3)


def main():
    pdf = Guia(format="A4")
    pdf.add_font("D", "", str(FONTES / "DejaVuSans.ttf"))
    pdf.add_font("D", "B", str(FONTES / "DejaVuSans-Bold.ttf"))
    pdf.set_margins(16, 16, 16)
    pdf.set_auto_page_break(True, 18)
    pdf.set_title("t3cine - como instalar")
    pdf.add_page()

    pdf.texto("A t3cine é a app para ver as séries e os filmes do t3cine. Funciona em **televisões e boxes "
              "Android** (Android TV, Google TV, Fire TV) e em **telemóveis Android**. Não há versão para iPhone.")
    pdf.destaque(f"Antes de começar, tenha à mão o **utilizador** e a **senha** que recebeu.\n"
                 f"Código para o Downloader: **{CODIGO}**")

    pdf.titulo("Na televisão (Android TV / Google TV)")
    pdf.passos([
        "Na loja **Google Play** da TV, procure **Downloader** (ícone laranja, de AFTVnews) e instale.",
        "Abra o Downloader. Se pedir acesso a ficheiros, escolha **Permitir**.",
        f"No campo de endereço, escreva **{CODIGO}** e carregue em **Go**.",
        "A app descarrega (uns 155 MB, pode levar alguns minutos). No fim aparece o ecrã de instalação.",
        "Se a TV disser que não pode instalar apps desta fonte, carregue em **Definições** e ative "
        "**Permitir desta fonte** para o Downloader. Volte atrás e carregue em **Instalar**.",
        "Se aparecer um aviso do Play Protect, escolha **Instalar mesmo assim**.",
        "Carregue em **Abrir**. No Downloader pode escolher **Delete** para apagar o ficheiro de "
        "instalação (a app fica instalada).",
    ])

    pdf.titulo("Na Fire TV (Amazon)")
    pdf.passos([
        "Na loja da Amazon, procure **Downloader** e instale.",
        "Vá a **Definições → A minha Fire TV → Opções de programador → Instalar apps desconhecidas** e "
        "ative o **Downloader**. Se não vir **Opções de programador**: em **A minha Fire TV → Acerca de**, "
        "carregue 7 vezes no nome do aparelho e volte atrás.",
        f"Abra o Downloader, escreva **{CODIGO}**, carregue em **Go** e depois em **Instalar** e **Abrir**.",
    ])

    pdf.add_page()
    pdf.titulo("No telemóvel Android")
    y = pdf.get_y()
    img = qrcode.make(f"https://{PAGINA}/", border=1)
    with tempfile.NamedTemporaryFile(suffix=".png") as f:
        img.save(f.name)
        pdf.image(f.name, 210 - 16 - 38, y, 38, 38)
    pdf.set_right_margin(16 + 44)
    pdf.passos([
        f"No navegador do telemóvel abra **{PAGINA}** (ou aponte a câmara a este código QR).",
        "Carregue em **Descarregar** e, no fim, abra o ficheiro **t3cine.apk**.",
        "Se o telemóvel pedir, permita **instalar apps desta fonte** para o navegador e carregue em **Instalar**.",
    ])
    pdf.set_right_margin(16)
    pdf.set_y(max(pdf.get_y(), y + 42))

    pdf.titulo("Primeira vez")
    pdf.passos([
        "Abra a **t3cine**. Liga-se sozinha ao servidor: não precisa de escrever endereço nenhum.",
        "Escreva o **utilizador** e a **senha** que recebeu.",
        "Para trocar a senha: **Definições → Conta → Mudar senha**.",
    ])

    pdf.titulo("Como se usa")
    pdf.texto("**Ecrã inicial:** em cima, a **Pesquisa** e até quando a sua conta está ativa. Por baixo, o que "
              "está a meio e o que já chegou para ver, e a seguir sugestões.")
    pdf.texto("**Pesquisar:** escreva o nome de uma série ou filme. O que já tem abre logo; o que ainda não "
              "tem pode ser **pedido**. Quando chegar, recebe uma mensagem na app.")
    pdf.texto("**Atualizações:** quando houver versão nova a app avisa. Também pode repetir o código "
              f"**{CODIGO}** no Downloader, que dá sempre a última versão.")

    pdf.titulo("Se algo não funcionar")
    pdf.texto("**\"Sem ligação ao t3cine\":** o t3cine só funciona a partir de Portugal. Se usar uma **VPN** "
              "(NordVPN, por exemplo), desligue-a ou exclua a t3cine nas definições da VPN "
              "(\"split tunneling\" / túnel dividido).")
    pdf.texto("**Senha errada:** depois de várias tentativas falhadas a conta fica bloqueada. Peça para a "
              "desbloquear.")
    pdf.texto("**A conta acabou:** a etiqueta no topo avisa uns dias antes. Depois de acabar, a app deixa de "
              "mostrar os conteúdos até a conta ser renovada.")

    saida = AQUI / "guia-instalacao.pdf"
    pdf.output(str(saida))
    print(saida)


if __name__ == "__main__":
    main()
