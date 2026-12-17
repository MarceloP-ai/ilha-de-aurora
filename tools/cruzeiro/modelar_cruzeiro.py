"""Bote salva-vidas e destrocos do cruzeiro — producao (ciclo novo aprovado).

Classificacao:
- Bote e casco: organicos, Blender por script (bpy/bmesh) -> GLB.
- Conteiner, caixa e barril: retos/montaveis, codigo parte a parte.
- Boia e ancora: props, Blender por script -> GLB.
Folha: workspace/user/files/402627_4_s32r.png
Briefing: bote 3,2 x 1,6 x 0,9 m; casco 4,8 x 1,8 x 3,4 m;
conteiner 2,4 x 2,4 x 2,6 m; caixa 1,1 m; barril 0,72 x 0,95 m;
boia 1,16 m; ancora 1,25 m. Nino 2,59 m.
Frente em +Y no Blender -> -Z no Godot (export Y-up).
Uso: ~/workspace/godot/blender-env/venv/bin/python modelar_cruzeiro.py --sem-render
GLB de producao sem texturas embutidas: destinos ligam ao
atlas partilhado materiais/texturas/cruzeiro_atlas.png.
"""
import json
import math
import os
import sys

import bpy  # primeiro: registra bmesh/mathutils
from mathutils import Vector

BASE = os.path.dirname(os.path.abspath(__file__))
PROJETO = os.path.abspath(os.path.join(BASE, "..", ".."))
SAIDA_GLB = os.path.join(PROJETO, "modelos", "cruzeiro")
sys.path.insert(0, BASE)
import modulo_comum as mc  # noqa: E402


# ---------- primitivas parametricas ----------
def _rot(p, euler):
    x, y, z = p
    ax, ay, az = euler
    y, z = y * math.cos(ax) - z * math.sin(ax), \
        y * math.sin(ax) + z * math.cos(ax)
    x, z = x * math.cos(ay) + z * math.sin(ay), \
        -x * math.sin(ay) + z * math.cos(ay)
    x, y = x * math.cos(az) - y * math.sin(az), \
        x * math.sin(az) + y * math.cos(az)
    return (x, y, z)


def caixa(geo, centro, tam, mat=0, euler=(0, 0, 0), cor=(1, 1, 1),
          uv_escala=0.55):
    """Caixa orientada; UV continuo em metros por face."""
    hx, hy, hz = (t / 2 for t in tam)
    cantos = {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                p = _rot((sx * hx, sy * hy, sz * hz), euler)
                cantos[(sx, sy, sz)] = geo.vert(
                    (centro[0] + p[0], centro[1] + p[1],
                     centro[2] + p[2]), cor)
    faces = [
        # frente +Y, tras -Y, direita +X, esquerda -X, topo, base
        ([(-1, 1, -1), (-1, 1, 1), (1, 1, 1), (1, 1, -1)],
         tam[0], tam[2]),
        ([(1, -1, -1), (1, -1, 1), (-1, -1, 1), (-1, -1, -1)],
         tam[0], tam[2]),
        ([(1, 1, -1), (1, 1, 1), (1, -1, 1), (1, -1, -1)],
         tam[1], tam[2]),
        ([(-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)],
         tam[1], tam[2]),
        ([(-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)],
         tam[0], tam[1]),
        ([(-1, 1, -1), (1, 1, -1), (1, -1, -1), (-1, -1, -1)],
         tam[0], tam[1]),
    ]
    for chaves, du, dv in faces:
        idx = [cantos[k] for k in chaves]
        uvs = [(0, 0), (0, dv * uv_escala),
               (du * uv_escala, dv * uv_escala), (du * uv_escala, 0)]
        geo.face(idx, uvs, mat)


def cilindro(geo, inicio, fim, r0, r1=None, lados=10, mat=0,
             cor=(1, 1, 1), tampas=True):
    if r1 is None:
        r1 = r0
    eixo = Vector(fim) - Vector(inicio)
    comp = eixo.length
    eixo.normalize()
    ajuda = Vector((0, 0, 1))
    if abs(eixo.dot(ajuda)) > 0.9:
        ajuda = Vector((1, 0, 0))
    u = eixo.cross(ajuda).normalized()
    v = eixo.cross(u).normalized()
    aneis = []
    for centro, raio in ((Vector(inicio), r0), (Vector(fim), r1)):
        anel = []
        for i in range(lados):
            ang = i * math.tau / lados
            p = centro + (u * math.cos(ang) + v * math.sin(ang)) * raio
            anel.append(geo.vert(tuple(p), cor))
        aneis.append(anel)
    for i in range(lados):
        j = (i + 1) % lados
        quad = [aneis[0][i], aneis[0][j], aneis[1][j], aneis[1][i]]
        uvs = [(i / lados * 2, 0), ((i + 1) / lados * 2, 0),
               ((i + 1) / lados * 2, comp * 0.55),
               (i / lados * 2, comp * 0.55)]
        geo.face(quad, uvs, mat)
    if tampas:
        for centro, anel, inverter in ((inicio, aneis[0], True),
                                       (fim, aneis[1], False)):
            c = geo.vert(tuple(centro), cor)
            for i in range(lados):
                j = (i + 1) % lados
                tri = [c, anel[j], anel[i]] if inverter else \
                    [c, anel[i], anel[j]]
                geo.face(tri, [(0.5, 0.5), (i / lados, 0),
                               ((i + 1) / lados, 0)], mat)


def tubo_caminho(geo, caminho, raio, lados=8, mats=(0,),
                 cor=(1, 1, 1), fechado=True):
    """Tubo ao longo de caminho no plano XY (secao radial/Z)."""
    n = len(caminho)
    aneis = []
    for i, centro in enumerate(caminho):
        ant = caminho[i - 1] if fechado or i > 0 else caminho[0]
        seg = caminho[(i + 1) % n] if fechado or i < n - 1 \
            else caminho[-1]
        tx, ty = seg[0] - ant[0], seg[1] - ant[1]
        comp = math.hypot(tx, ty) or 1.0
        rx, ry = ty / comp, -tx / comp  # radial para fora
        if rx * centro[0] + ry * centro[1] < 0:
            rx, ry = -rx, -ry
        anel = []
        for k in range(lados):
            phi = k * math.tau / lados
            p = (centro[0] + rx * math.cos(phi) * raio,
                 centro[1] + ry * math.cos(phi) * raio,
                 centro[2] + math.sin(phi) * raio)
            anel.append(geo.vert(p, cor))
        aneis.append(anel)
    limite = n if fechado else n - 1
    for i in range(limite):
        j = (i + 1) % n
        mat = mats[i % len(mats)] if isinstance(mats, tuple) else mats
        for k in range(lados):
            l = (k + 1) % lados
            quad = [aneis[i][k], aneis[j][k], aneis[j][l], aneis[i][l]]
            uvs = [(i * 0.22, k / lados * 1.6),
                   ((i + 1) * 0.22, k / lados * 1.6),
                   ((i + 1) * 0.22, (k + 1) / lados * 1.6),
                   (i * 0.22, (k + 1) / lados * 1.6)]
            geo.face(quad, uvs, mat)


def caminho_retangulo_arredondado(hx, hy, raio_canto, z, n_arco=5):
    """Caminho fechado: lados retos + cantos em arco."""
    pontos = []
    centros = [(hx - raio_canto, hy - raio_canto),
               (-(hx - raio_canto), hy - raio_canto),
               (-(hx - raio_canto), -(hy - raio_canto)),
               (hx - raio_canto, -(hy - raio_canto))]
    inicios = [0, math.pi / 2, math.pi, 3 * math.pi / 2]
    for (cx, cy), a0 in zip(centros, inicios):
        for k in range(n_arco + 1):
            ang = a0 + k / n_arco * math.pi / 2
            ponto = (cx + math.cos(ang) * raio_canto,
                     cy + math.sin(ang) * raio_canto, z)
            # Cantos com hx=raio duplicam o ponto de juncao.
            if not pontos or math.dist(ponto, pontos[-1]) > 1e-6:
                pontos.append(ponto)
    if len(pontos) > 1 and math.dist(pontos[0], pontos[-1]) < 1e-6:
        pontos.pop()
    return pontos


def caminho_circulo(centro, raio, n=16):
    return [(centro[0] + math.cos(i * math.tau / n) * raio,
             centro[1] + math.sin(i * math.tau / n) * raio,
             centro[2]) for i in range(n)]


def disco_frente(geo, centro, raio, mat=0, cor=(1, 1, 1), lados=14):
    """Disco no plano XZ, normal +Y (frente)."""
    c = geo.vert(centro, cor)
    anel = []
    for i in range(lados):
        ang = i * math.tau / lados
        anel.append(geo.vert(
            (centro[0] + math.cos(ang) * raio, centro[1],
             centro[2] + math.sin(ang) * raio), cor))
    for i in range(lados):
        j = (i + 1) % lados
        geo.face([c, anel[j], anel[i]],
                 [(0.5, 0.5), (i / lados, 0), ((i + 1) / lados, 0)],
                 mat)


def anel_frente(geo, centro, raio, tubo, mat=0, cor=(1, 1, 1),
                lados=14, secao=6):
    """Toro no plano XZ (aro de vigia / argola da ancora)."""
    aneis = []
    for i in range(lados):
        ang = i * math.tau / lados
        cx = centro[0] + math.cos(ang) * raio
        cz = centro[2] + math.sin(ang) * raio
        anel = []
        for k in range(secao):
            phi = k * math.tau / secao
            p = (cx + math.cos(ang) * math.cos(phi) * tubo,
                 centro[1] + math.sin(phi) * tubo,
                 cz + math.sin(ang) * math.cos(phi) * tubo)
            anel.append(geo.vert(p, cor))
        aneis.append(anel)
    for i in range(lados):
        j = (i + 1) % lados
        for k in range(secao):
            l = (k + 1) % secao
            geo.face([aneis[i][k], aneis[j][k], aneis[j][l],
                      aneis[i][l]],
                     [(i * 0.2, k / secao), ((i + 1) * 0.2, k / secao),
                      ((i + 1) * 0.2, (k + 1) / secao),
                      (i * 0.2, (k + 1) / secao)], mat)


# ---------- materiais por destino ----------
def materiais():
    # Producao: sem texturas embutidas nos GLB. O nome do
    # material e o destino no atlas partilhado do cruzeiro
    # (scripts/cruzeiro.gd + shaders/cruzeiro.gdshader).
    def t(nome, rug=0.85, esp=0.04):
        return mc.material(nome, cor=(1, 1, 1, 1),
                           rugosidade=rug, especular=esp)
    return {
        "bote": t("BoteLaranja", 0.62, 0.08),
        "branco": t("CascoBranco", 0.78, 0.05),
        "azul": t("CascoAzul", 0.78, 0.05),
        "madeira": t("MadeiraClara", 0.92),
        "metal": t("MetalEnferrujado", 0.82, 0.06),
        "colete": t("ColeteLaranja", 0.9),
        "corda": mc.material("Corda", cor=(0.72, 0.58, 0.38, 1),
                             rugosidade=1.0),
        "escuro": mc.material("InteriorEscuro",
                              cor=(0.10, 0.13, 0.16, 1),
                              rugosidade=0.95),
        "vidro": mc.material("VigiaQuebrada",
                             cor=(0.08, 0.22, 0.30, 1),
                             rugosidade=0.35, especular=0.12),
        "musgo": mc.material("Musgo", cor=(0.20, 0.34, 0.17, 1),
                             rugosidade=1.0),
        "areia_molhada": mc.material(
            "AreiaMolhada", cor=(0.62, 0.58, 0.44, 1),
            rugosidade=1.0),
    }


# ---------- pecas ----------
def construir_bote():
    partes = []
    # Tubo inflavel: caminho arredondado, faixas brancas por trecho.
    g = mc.Geometria()
    caminho = caminho_retangulo_arredondado(0.53, 1.33, 0.53, 0.48,
                                            n_arco=3)
    # 24 trechos; branco nos cantos (trechos 2,8,14,20 aprox.)
    mats_trecho = tuple(1 if i in (1, 5, 9, 13)
                        else 0 for i in range(len(caminho)))
    tubo_caminho(g, caminho, 0.27, lados=8, mats=mats_trecho)
    partes.append(("TuboInflavel", g, ["bote", "branco"]))
    # Fundo e casco inferior.
    g = mc.Geometria()
    caixa(g, (0, 0, 0.16), (1.28, 2.72, 0.30), 0,
          cor=(0.82, 0.80, 0.78))
    caixa(g, (0, 0, 0.315), (1.02, 2.38, 0.05), 1)
    partes.append(("FundoBote", g, ["bote", "areia_molhada"]))
    # Bancos de madeira com apoios.
    g = mc.Geometria()
    for y in (-0.72, 0.62):
        caixa(g, (0, y, 0.55), (1.06, 0.34, 0.07), 0)
        for x in (-0.42, 0.42):
            caixa(g, (x, y, 0.42), (0.09, 0.28, 0.20), 0,
                  cor=(0.85, 0.82, 0.78))
    partes.append(("Bancos", g, ["madeira"]))
    # Corda lateral, pegas e remo.
    g = mc.Geometria()
    caminho_corda = caminho_retangulo_arredondado(
        0.76, 1.54, 0.76, 0.40, n_arco=3)
    tubo_caminho(g, caminho_corda, 0.028, lados=5, mats=(0,))
    for x, y in ((-0.72, 0.55), (0.72, 0.55), (-0.72, -0.55),
                 (0.72, -0.55), (0, 1.52), (0, -1.52)):
        caixa(g, (x, y, 0.66), (0.20, 0.07, 0.06), 1)
    partes.append(("CordaEPegas", g, ["corda", "escuro"]))
    g = mc.Geometria()
    cilindro(g, (0.34, 1.18, 0.88), (0.52, -0.10, 0.42),
             0.035, 0.030, lados=7, mat=0)
    caixa(g, (0.56, -0.34, 0.36), (0.20, 0.55, 0.045), 0,
          euler=(0.35, 0, -0.10))
    partes.append(("Remo", g, ["madeira"]))
    # Colete dobrado e corda enrolada no fundo.
    g = mc.Geometria()
    caixa(g, (-0.24, 0.05, 0.40), (0.42, 0.55, 0.13), 0,
          euler=(0, 0, 0.18))
    caixa(g, (-0.24, 0.05, 0.475), (0.44, 0.10, 0.03), 1,
          euler=(0, 0, 0.18))
    for dz, r in ((0.0, 0.20), (0.055, 0.16)):
        tubo_caminho(g, caminho_circulo((0.28, -0.28, 0.37 + dz),
                                        r, n=9),
                     0.032, lados=4, mats=(2,))
    partes.append(("ColeteECorda", g, ["colete", "escuro", "corda"]))
    return partes


def construir_casco():
    partes = []
    g = mc.Geometria()
    # Fatias verticais: fundo curvo, topo e borda rasgada a direita.
    n = 13
    for i in range(n):
        x = -2.4 + (i + 0.5) * (4.8 / n)
        t = i / (n - 1)
        profundidade = 1.55 - 0.55 * (abs(t - 0.38) ** 1.6) * 1.7
        fundo = 0.62 * (abs(t - 0.36) ** 1.5) * 2.2
        if i >= 11:
            fundo += 0.35 * (i - 10)
        topo = 3.00 - (0.55 if i == 0 else 0) \
            - (0.75 if i == 11 else 0) - (1.25 if i == 12 else 0)
        meio = 1.45
        caixa(g, (x, 0, (fundo + meio) / 2),
              (4.8 / n + 0.012, profundidade, meio - fundo), 1)
        caixa(g, (x, 0, (meio + topo) / 2),
              (4.8 / n + 0.012, profundidade * 0.96, topo - meio), 0)
    # Convés e cavidade escura da borda rasgada.
    caixa(g, (-0.55, 0, 3.04), (3.55, 1.42, 0.10), 0,
          cor=(0.90, 0.90, 0.88))
    caixa(g, (2.05, -0.32, 1.75), (0.30, 0.62, 1.70), 2)
    # Dentes da chapa rasgada.
    for x, z, alt in ((2.00, 2.78, 0.40), (2.24, 2.20, 0.52),
                      (2.32, 1.45, 0.46), (2.18, 0.82, 0.38)):
        caixa(g, (x, 0.30, z), (0.30, 0.10, alt), 0,
              euler=(0, 0.25, 0.15))
    partes.append(("Casco", g, ["branco", "azul", "escuro"]))
    # Vigias: aro de metal e vidro quebrado escuro.
    g = mc.Geometria()
    for x in (-1.55, -0.45, 0.65):
        y = 0.80
        anel_frente(g, (x, y, 2.25), 0.34, 0.075, mat=0,
                    lados=12, secao=5)
        disco_frente(g, (x, y - 0.015, 2.25), 0.31, mat=1,
                     lados=12)
        for ang in (0.5, 2.9):
            caixa(g, (x + math.cos(ang) * 0.22, y + 0.01,
                      2.25 + math.sin(ang) * 0.22),
                  (0.16, 0.03, 0.10), 1, euler=(0, 0, ang))
    partes.append(("Vigias", g, ["metal", "vidro"]))
    # Guarda-corpo do convés, quebrado a direita.
    g = mc.Geometria()
    for x in (-2.05, -1.35, -0.65, 0.05, 0.75):
        cilindro(g, (x, 0.58, 3.06), (x, 0.58, 3.40),
                 0.035, lados=5, mat=0)
    cilindro(g, (-2.05, 0.58, 3.40), (0.75, 0.58, 3.40),
             0.035, lados=5, mat=0)
    cilindro(g, (-2.05, 0.58, 3.23), (0.75, 0.58, 3.23),
             0.028, lados=5, mat=0)
    cilindro(g, (0.75, 0.58, 3.40), (1.25, 0.50, 3.12),
             0.035, lados=5, mat=0)
    partes.append(("GuardaCorpo", g, ["metal"]))
    # Musgo e pedras na base.
    g = mc.Geometria()
    for x, z, s in ((-2.0, 0.35, 0.55), (-1.1, 0.18, 0.42),
                    (-0.2, 0.30, 0.62), (0.8, 0.16, 0.45),
                    (1.7, 0.28, 0.52)):
        caixa(g, (x, 0.68, max(z, 0.24)), (s, 0.16, s * 0.62), 0,
              euler=(0.2, 0.1, x))
    partes.append(("MusgoBase", g, ["musgo"]))
    return partes


def construir_conteiner():
    partes = []
    g = mc.Geometria()
    # Paredes, teto, fundo e interior escuro.
    caixa(g, (-1.17, 0, 1.30), (0.08, 2.40, 2.60), 0)
    caixa(g, (1.17, 0, 1.30), (0.08, 2.40, 2.60), 0)
    caixa(g, (0, -1.17, 1.30), (2.40, 0.08, 2.60), 0)
    caixa(g, (0, 0, 2.56), (2.40, 2.40, 0.10), 0)
    caixa(g, (0, 0, 0.06), (2.40, 2.40, 0.12), 1)
    caixa(g, (0, -0.25, 1.28), (2.05, 1.75, 2.30), 2)
    # Nervuras verticais das laterais e do fundo.
    for lado in (-1, 1):
        for k in range(7):
            y = -1.02 + k * 0.34
            caixa(g, (lado * 1.225, y, 1.30), (0.05, 0.16, 2.42), 0,
                  cor=(0.88, 0.90, 0.94))
    for k in range(7):
        x = -1.02 + k * 0.34
        caixa(g, (x, -1.225, 1.30), (0.16, 0.05, 2.42), 0,
              cor=(0.88, 0.90, 0.94))
    # Moldura frontal e cantos de metal.
    for x in (-1.16, 1.16):
        caixa(g, (x, 1.19, 1.30), (0.12, 0.10, 2.60), 1)
    caixa(g, (0, 1.19, 2.54), (2.40, 0.10, 0.14), 1)
    caixa(g, (0, 1.19, 0.10), (2.40, 0.10, 0.16), 1)
    for x in (-1.16, 1.16):
        for y in (-1.16, 1.16):
            for z in (0.10, 2.50):
                caixa(g, (x, y, z), (0.20, 0.20, 0.20), 1)
    # Porta esquerda fechada, com nervuras e trincos.
    caixa(g, (-0.59, 1.20, 1.30), (1.10, 0.07, 2.38), 0)
    for k in range(3):
        caixa(g, (-0.92 + k * 0.34, 1.245, 1.30),
              (0.15, 0.04, 2.25), 0, cor=(0.88, 0.90, 0.94))
    for x in (-0.28, -0.10):
        cilindro(g, (x, 1.27, 0.35), (x, 1.27, 2.25),
                 0.028, lados=6, mat=1)
    partes.append(("Conteiner", g, ["azul", "metal", "escuro"]))
    # Porta direita aberta: geometria relativa a dobradica
    # (x=1.16, y=1.20), pivo na origem do objeto.
    g = mc.Geometria()
    ang = math.radians(68)
    dirx, diry = -math.cos(ang), math.sin(ang)
    # Painel da porta girado em torno da dobradica.
    centro = (dirx * 0.55, diry * 0.55, 1.30)
    caixa(g, centro, (1.10, 0.07, 2.38), 0, euler=(0, 0, -ang))
    for k in range(3):
        d = 0.22 + k * 0.34
        caixa(g, (dirx * d - diry * 0.045, diry * d + dirx * 0.045,
                  1.30), (0.15, 0.04, 2.25), 0, euler=(0, 0, -ang),
              cor=(0.88, 0.90, 0.94))
    for d in (0.88, 1.04):
        cilindro(g, (dirx * d - diry * 0.07, diry * d + dirx * 0.07,
                     0.35),
                 (dirx * d - diry * 0.07, diry * d + dirx * 0.07,
                  2.25), 0.028, lados=6, mat=1)
    partes.append(("PortaConteiner", g, ["azul", "metal"]))
    return partes


def construir_caixa():
    g = mc.Geometria()
    caixa(g, (0, 0, 0.55), (1.04, 1.04, 1.04), 0)
    # Sarrafos das arestas e diagonal frontal/lateral.
    for x in (-0.50, 0.50):
        for y in (-0.50, 0.50):
            caixa(g, (x, y, 0.55), (0.13, 0.13, 1.10), 0,
                  cor=(0.82, 0.78, 0.72))
    for z in (0.08, 1.02):
        caixa(g, (0, 0.52, z), (1.10, 0.10, 0.13), 0,
              cor=(0.82, 0.78, 0.72))
        caixa(g, (0, -0.52, z), (1.10, 0.10, 0.13), 0,
              cor=(0.82, 0.78, 0.72))
        caixa(g, (0.52, 0, z), (0.10, 1.10, 0.13), 0,
              cor=(0.82, 0.78, 0.72))
        caixa(g, (-0.52, 0, z), (0.10, 1.10, 0.13), 0,
              cor=(0.82, 0.78, 0.72))
    caixa(g, (0, 0.545, 0.57), (1.18, 0.06, 0.16), 0,
          euler=(0, 0.72, 0), cor=(0.86, 0.82, 0.76))
    caixa(g, (0.545, 0, 0.57), (0.06, 1.18, 0.16), 0,
          euler=(0.72, 0, 0), cor=(0.86, 0.82, 0.76))
    for x in (-0.52, 0.52):
        for y in (-0.52, 0.52):
            for z in (0.085, 1.015):
                caixa(g, (x, y, z), (0.17, 0.17, 0.17), 1)
    return [("CaixaSuprimentos", g, ["madeira", "metal"])]


def construir_barril():
    g = mc.Geometria()
    cilindro(g, (0, 0, 0.0), (0, 0, 0.93), 0.36, 0.36,
             lados=14, mat=0)
    for z in (0.24, 0.50, 0.76):
        cilindro(g, (0, 0, z - 0.035), (0, 0, z + 0.035),
                 0.378, 0.378, lados=14, mat=0,
                 cor=(0.78, 0.76, 0.74), tampas=False)
    cilindro(g, (0.16, 0.10, 0.93), (0.16, 0.10, 0.99),
             0.055, lados=8, mat=0, cor=(0.70, 0.68, 0.66))
    return [("Barril", g, ["metal"])]


def construir_boia():
    g = mc.Geometria()
    caminho = caminho_circulo((0, 0, 0.16), 0.42, n=12)
    mats = tuple(1 if (i // 2) % 2 else 0 for i in range(12))
    tubo_caminho(g, caminho, 0.16, lados=6, mats=mats)
    tubo_caminho(g, caminho_circulo((0, 0, 0.16), 0.585, n=12),
                 0.022, lados=4, mats=(2,))
    return [("Boia", g, ["colete", "branco", "corda"])]


def construir_ancora():
    g = mc.Geometria()
    cilindro(g, (0, 0, 0.07), (0, 0, 0.97), 0.055, lados=6, mat=0)
    cilindro(g, (-0.34, 0, 0.81), (0.34, 0, 0.81), 0.045,
             lados=6, mat=0)
    for x in (-0.36, 0.36):
        caixa(g, (x, 0, 0.81), (0.10, 0.10, 0.10), 0)
    anel_frente(g, (0, 0, 1.07), 0.11, 0.032, mat=0,
                lados=10, secao=4)
    # Bracos curvos em segmentos e unhas achatadas.
    for lado in (-1, 1):
        pontos = [(0, 0, 0.13), (lado * 0.22, 0, 0.055),
                  (lado * 0.40, 0, 0.13), (lado * 0.48, 0, 0.31)]
        for a, b in zip(pontos, pontos[1:]):
            cilindro(g, a, b, 0.052, 0.046, lados=6, mat=0)
        caixa(g, (lado * 0.50, 0, 0.39), (0.28, 0.07, 0.32), 0,
              euler=(0, lado * 0.55, 0))
    # Corda enrolada na haste.
    for z in (0.67, 0.74):
        tubo_caminho(g, caminho_circulo((0, 0, z), 0.085, n=8),
                     0.026, lados=4, mats=(1,))
    cilindro(g, (0.07, 0.03, 0.69), (0.30, 0.10, 0.31),
             0.026, lados=5, mat=1)
    return [("Ancora", g, ["metal", "corda"])]


PECAS = [
    ("bote_salva_vidas", construir_bote, 900,
     [1.6, 3.2, 0.9], "organico (Blender por script)"),
    ("casco_cruzeiro", construir_casco, 1400,
     [4.8, 1.8, 3.4], "organico (Blender por script)"),
    ("conteiner", construir_conteiner, 900,
     [2.4, 2.4, 2.6], "reto/montavel (codigo parte a parte)"),
    ("caixa_suprimentos", construir_caixa, 400,
     [1.1, 1.1, 1.1], "reto/montavel (codigo parte a parte)"),
    ("barril", construir_barril, 300,
     [0.72, 0.72, 0.95], "reto/montavel (codigo parte a parte)"),
    ("boia", construir_boia, 300,
     [1.16, 1.16, 0.32], "prop (Blender por script)"),
    ("ancora", construir_ancora, 500,
     [1.1, 0.3, 1.25], "prop (Blender por script)"),
]

COLISORES = {
    "bote_salva_vidas": "caixa 1,45 x 0,75 x 3,0 m (Godot), "
                        "interior livre para o Nino deitado",
    "casco_cruzeiro": "caixa 4,7 x 3,2 x 1,6 m (Godot)",
    "conteiner": "caixa 2,4 x 2,6 x 2,4 m (Godot); porta com "
                 "pivo na dobradica",
    "caixa_suprimentos": "caixa 1,1 m",
    "barril": "cilindro r=0,36 m, h=0,95 m",
    "boia": "caixa 1,1 x 0,35 x 1,1 m deitada na areia",
    "ancora": "caixa 1,05 x 1,2 x 0,3 m",
}


def figura_escala(pos_x):
    mat = mc.material("FiguraEscala", cor=(0.75, 0.75, 0.75, 1))
    pecas = [((pos_x, 0, 1.30), (0.52, 0.30, 1.10)),
             ((pos_x, 0, 2.22), (0.55, 0.55, 0.74)),
             ((pos_x - 0.15, 0, 0.375), (0.20, 0.24, 0.75)),
             ((pos_x + 0.15, 0, 0.375), (0.20, 0.24, 0.75))]
    objs = []
    for i, (centro, tam) in enumerate(pecas):
        bpy.ops.mesh.primitive_cube_add(location=centro)
        obj = bpy.context.active_object
        obj.name = "FiguraEscala%d" % i
        obj.dimensions = tam
        bpy.ops.object.transform_apply(scale=True)
        obj.data.materials.append(mat)
        objs.append(obj)
    return objs


def renderizar(grupos):
    """Vistas fixas do conjunto com figura de 2,59 m."""
    # Posicoes so para render (GLB ja exportados na origem).
    posicoes = {
        "bote_salva_vidas": (-3.4, 1.9, 0),
        "casco_cruzeiro": (1.6, -1.4, 0),
        "conteiner": (5.6, 1.8, 0),
        "caixa_suprimentos": (-0.6, 2.6, 0),
        "barril": (0.9, 2.7, 0),
        "boia": (-1.9, 3.4, 0),
        "ancora": (2.3, 3.3, 0),
    }
    for nome, objetos in grupos.items():
        for obj in objetos:
            if nome == "conteiner" and obj.name == "PortaConteiner":
                obj.location = (5.6 + 1.16, 1.8 + 1.20, 0)
            else:
                obj.location = posicoes[nome]
    cena = bpy.context.scene
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 24
    cena.cycles.use_denoising = False
    cena.render.resolution_x = 1200
    cena.render.resolution_y = 850
    cena.world = bpy.data.worlds.new("Mundo")
    cena.world.use_nodes = True
    fundo = cena.world.node_tree.nodes["Background"]
    fundo.inputs[0].default_value = (0.92, 0.93, 0.94, 1)
    fundo.inputs[1].default_value = 0.55
    sol_data = bpy.data.lights.new("SolRender", "SUN")
    sol_data.energy = 3.2
    sol = bpy.data.objects.new("SolRender", sol_data)
    cena.collection.objects.link(sol)
    sol.rotation_euler = (math.radians(52), 0, math.radians(-38))
    bpy.ops.mesh.primitive_plane_add(size=26, location=(1.0, 0.6, -0.001))
    chao = bpy.context.active_object
    chao.name = "ChaoRender"
    chao.data.materials.append(
        mc.material("Chao", cor=(0.86, 0.82, 0.70, 1)))
    figura = figura_escala(-5.6)
    cam_data = bpy.data.cameras.new("CameraRender")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("CameraRender", cam_data)
    cena.collection.objects.link(cam)
    cena.camera = cam
    alvo = Vector((0.8, 0.6, 1.15))
    vistas = {
        "blender-frente": (Vector((0.8, 16, 1.15)), 13.5),
        "blender-lado": (Vector((16, 0.6, 1.15)), 11.0),
        "blender-tres-quartos": (Vector((10.5, 11.5, 8.5)), 12.5),
    }
    for nome, (pos, escala) in vistas.items():
        cam.location = pos
        cam.rotation_euler = (alvo - pos).to_track_quat(
            "-Z", "Y").to_euler()
        cam_data.ortho_scale = escala
        cena.render.filepath = os.path.join(BASE, nome + ".png")
        bpy.ops.render.render(write_still=True)
        print("render", nome)


def main():
    os.makedirs(SAIDA_GLB, exist_ok=True)
    mc.cena_limpa()
    mats = materiais()
    cartao = {"conjunto": "Bote salva-vidas e destrocos do cruzeiro",
              "nino_m": 2.59, "pecas": []}
    grupos = {}
    for nome, construtor, orcamento, alvo, classe in PECAS:
        objetos = []
        tris_parte = {}
        destinos = {}
        for parte, geo, chaves in construtor():
            objetos.append(mc.objeto(
                parte, geo, [mats[c] for c in chaves]))
            tris_parte[parte] = geo.tris()
            destinos[parte] = [mats[c].name for c in chaves]
        mins, maxs = mc.dimensoes(objetos)
        dims = [round(maxs[i] - mins[i], 3) for i in range(3)]
        total = sum(tris_parte.values())
        tamanho = mc.exportar_glb(
            os.path.join(SAIDA_GLB, nome + ".glb"), objetos)
        print(nome, "tris", total, "/", orcamento, tris_parte,
              "dims Blender xyz", dims, "base z", round(mins[2], 3),
              "bytes", tamanho)
        cartao["pecas"].append({
            "ficheiro": nome + ".glb", "classificacao": classe,
            "medidas_alvo_m": alvo, "dimensoes_m": {
                "largura_x": dims[0], "profundidade_y": dims[1],
                "altura_z": dims[2]},
            "base_z": round(mins[2], 4),
            "triangulos": total, "orcamento_tris": orcamento,
            "tris_por_parte": tris_parte,
            "destinos": destinos,
            "colisor_proposto": COLISORES[nome],
            "bytes": tamanho})
        grupos[nome] = objetos
    cartao["triangulos_conjunto"] = sum(
        p["triangulos"] for p in cartao["pecas"])
    with open(os.path.join(BASE, "cartao_asset.json"), "w") as f:
        json.dump(cartao, f, indent=1, ensure_ascii=False)
    print("conjunto tris", cartao["triangulos_conjunto"])
    if "--sem-render" not in sys.argv:
        renderizar(grupos)


if __name__ == "__main__":
    main()
