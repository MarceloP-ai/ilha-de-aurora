"""Amontoado de folhas caidas — producao pelo ciclo novo.

Classificacao: organico repetido. Blender por script (bpy/bmesh)
gera GLB; no jogo entra instanciado em MultiMesh.
Folha: workspace/user/files/399643_24_gmy6.png
Briefing: base de folhas + camada superior + galhos + frutinhas;
0,55 m altura, 1,8 m largura, 1,5 m profundidade; Nino 2,59 m.
Frente em +Y no Blender -> -Z no Godot (export Y-up).
Orcamento: prop ate 300 triangulos por variante.
Uso: ~/workspace/godot/blender-env/venv/bin/python tools/amontoado_folhas/modelar_amontoado.py
Saida: modelos/amontoados/*.glb SEM texturas embutidas (atlas
partilhado materiais/texturas/amontoado_folhas_atlas.png ligado
no Godot por destino de material; ver scripts/amontoados_gestor.gd).
"""
import json
import math
import os
import random
import sys

import bpy  # primeiro: registra bmesh/mathutils
from mathutils import Vector

BASE = os.path.dirname(os.path.abspath(__file__))
RAIZ = os.path.abspath(os.path.join(BASE, "..", ".."))
SAIDA = os.path.join(RAIZ, "modelos", "amontoados")
sys.path.insert(0, BASE)
import modulo_comum as mc  # noqa: E402

ALTURA = 0.56
RAIO_X = 0.86
RAIO_Y = 0.72
ESCALA_UV = 0.85  # textura repete a cada ~1,18 m; folha ~0,2 m


def uv_folha(p, desloc):
    return (p[0] * ESCALA_UV + desloc[0],
            p[1] * ESCALA_UV + desloc[1])


def altura_perfil(x, y, rx, ry, altura):
    """Altura do domo em aneis (nao da elipse) no ponto (x, y).

    A elipse fica acima dos aneis na borda; usar ela para assentar
    abas/almofadas/frutinhas deixava as pecas flutuando.
    Perfil conservador dos niveis do domo perto.
    """
    q = math.hypot(x / rx, y / ry)
    pontos = [(0.0, 0.80), (0.64, 0.72), (0.90, 0.38), (1.0, 0.0)]
    if q >= 1.0:
        return 0.0
    for (q0, z0), (q1, z1) in zip(pontos, pontos[1:]):
        if q <= q1:
            return altura * (z0 + (z1 - z0) * (q - q0) / (q1 - q0))
    return 0.0


def domo(geo, centro, rx, ry, niveis, lados, rng, desloc_uv,
         sombra_base, material_idx=0, fechar_base=True):
    """Domo lobado por aneis. niveis: [(z, escala_raio)].

    Lobos harmonicos + tremida maior na saia quebram a silhueta
    de domo liso; o topo deslocado evita o pico centrado.
    """
    aneis = []
    rot = rng.uniform(0, math.tau)
    fase = rng.uniform(0, math.tau)
    for z, escala in niveis:
        anel = []
        for i in range(lados):
            ang = rot + i * math.tau / lados
            lobo = (1.0 + 0.075 * math.sin(3 * ang + fase)
                    + 0.05 * math.sin(5 * ang - fase))
            # Saia mais irregular que o topo.
            forca = 1.15 - 0.55 * escala
            tremida = rng.uniform(0.88, 1.02)
            fator = escala * tremida * (1.0 + (lobo - 1.0) * forca)
            zj = z if z == 0 else z + rng.uniform(-0.022, 0.022)
            p = (centro[0] + math.cos(ang) * rx * fator,
                 centro[1] + math.sin(ang) * ry * fator,
                 zj)
            t = z / ALTURA
            sombra = sombra_base + 0.16 * t + rng.uniform(-0.045, 0.045)
            anel.append(geo.vert(p, (sombra * 0.96, sombra,
                                     sombra * 0.88)))
        aneis.append(anel)
    for nivel in range(len(aneis) - 1):
        inf, sup = aneis[nivel], aneis[nivel + 1]
        for i in range(lados):
            j = (i + 1) % lados
            quad = [inf[i], inf[j], sup[j], sup[i]]
            # UV cilindrico na lateral: folhas enrolam o monte
            # sem listras verticais esticadas da projecao planar.
            circ = math.pi * (rx + ry)
            u0 = rot / math.tau * circ * ESCALA_UV + desloc_uv[0]
            du = circ / lados * ESCALA_UV
            z0, z1 = niveis[nivel][0], niveis[nivel + 1][0]
            # v mais denso que u: sem isto as folhas da lateral
            # esticam na vertical (altura curta, circunferencia longa).
            uvs = [(u0 + i * du, z0 * ESCALA_UV * 1.7 + desloc_uv[1]),
                   (u0 + (i + 1) * du,
                    z0 * ESCALA_UV * 1.7 + desloc_uv[1]),
                   (u0 + (i + 1) * du,
                    z1 * ESCALA_UV * 1.7 + desloc_uv[1]),
                   (u0 + i * du, z1 * ESCALA_UV * 1.7 + desloc_uv[1])]
            geo.face(quad, uvs, material_idx)
    # Tampa superior levemente levantada.
    z_topo = niveis[-1][0] + 0.03
    sombra = sombra_base + 0.18
    centro_topo = geo.vert(
        (centro[0] + rng.uniform(-0.09, 0.09),
         centro[1] + rng.uniform(-0.07, 0.07), z_topo),
        (sombra, sombra, sombra))
    topo = aneis[-1]
    for i in range(lados):
        j = (i + 1) % lados
        tri = [centro_topo, topo[i], topo[j]]
        geo.face(tri,
                 [uv_folha(geo.verts[k], desloc_uv) for k in tri],
                 material_idx)
    if fechar_base:
        centro_base = geo.vert((centro[0], centro[1], niveis[0][0]),
                               (0.7, 0.7, 0.7))
        base = aneis[0]
        for i in range(lados):
            j = (i + 1) % lados
            tri = [centro_base, base[j], base[i]]
            geo.face(tri,
                     [uv_folha(geo.verts[k], desloc_uv) for k in tri],
                     material_idx)
    return z_topo


def almofada(geo, centro, raio, rng, desloc_uv, material_idx,
             rx, ry, altura):
    """Camada de folhas achatada sobre a superficie do monte."""
    lados = 5
    rot = rng.uniform(0, math.tau)
    anel, saia = [], []
    for i in range(lados):
        ang = rot + i * math.tau / lados
        tremida = rng.uniform(0.85, 1.05)
        x = centro[0] + math.cos(ang) * raio * tremida
        y = centro[1] + math.sin(ang) * raio * 0.82 * tremida
        z = altura_perfil(x, y, rx, ry, altura) + 0.006
        tinta = (0.68, 0.74, 0.50) if material_idx == 1 else (1.02, 1.02, 1.02)
        anel.append(geo.vert((x, y, z), tinta))
        # Saia enterrada no monte: a almofada nao flutua pela borda.
        z_saia = max(0.008, altura_perfil(x, y, rx, ry, altura) - 0.10)
        saia.append(geo.vert((x * 0.99, y * 0.99, z_saia),
                             tuple(c * 0.82 for c in tinta)))
    zc = altura_perfil(centro[0], centro[1], rx, ry, altura) + 0.04
    tinta_c = (0.72, 0.78, 0.54) if material_idx == 1 else (1.06, 1.06, 1.06)
    centro_v = geo.vert((centro[0], centro[1], zc), tinta_c)
    for i in range(lados):
        j = (i + 1) % lados
        tri = [centro_v, anel[i], anel[j]]
        geo.face(tri,
                 [uv_folha(geo.verts[k], desloc_uv) for k in tri],
                 material_idx)
        quad = [saia[i], saia[j], anel[j], anel[i]]
        geo.face(quad,
                 [uv_folha(geo.verts[k], desloc_uv) for k in quad],
                 material_idx)


def aba_folha(geo, ang, frac, comp, larg, rng, desloc_uv,
              material_idx, rx, ry, altura):
    """Placa de folhas em pentagono transbordando a borda.

    Ancorada nos tres pontos: base enterrada no monte, meio
    deitado sobre a encosta e ponta encostando no chao.
    Antes a base usava a elipse (acima dos aneis) e a ponta
    descia so 0,10 m: as abas flutuavam a 0,20-0,31 m do solo.
    3 triangulos por aba.
    """
    dirx, diry = math.cos(ang), math.sin(ang)
    perpx, perpy = -diry, dirx
    bx, by = dirx * rx * frac, diry * ry * frac
    # Comprimento ate a ponta passar da saia do monte (q ~1,05).
    r_dir = 1.0 / math.hypot(dirx / rx, diry / ry)
    comp = (rng.uniform(0.97, 1.03) - frac) * r_dir
    # Pontos: base estreita, meio largo, ponta fora do monte.
    specs = [(0.0, -0.35), (0.45, -0.55), (1.0, 0.0),
             (0.45, 0.55), (0.0, 0.35)]
    verts = []
    tinta = ((0.70, 0.76, 0.52) if material_idx == 1
             else (rng.uniform(0.92, 1.05),) * 3)
    for ao_longo, lado in specs:
        x = bx + dirx * comp * ao_longo + perpx * larg * lado
        y = by + diry * comp * ao_longo + perpy * larg * lado
        if ao_longo == 0.0:
            z = altura_perfil(x, y, rx, ry, altura) - 0.06
        elif ao_longo < 1.0:
            z = altura_perfil(x, y, rx, ry, altura) + 0.004
        else:
            z = rng.uniform(0.012, 0.03)  # ponta no chao
        verts.append(geo.vert((x, y, z), tinta))
    for tri in ((0, 1, 4), (1, 2, 3), (1, 3, 4)):
        idx = [verts[k] for k in tri]
        geo.face(idx,
                 [uv_folha(geo.verts[k], desloc_uv) for k in idx],
                 material_idx)


def prisma(geo, inicio, fim, r0, r1, lados=5):
    """Galho afunilado; UV v ao longo do comprimento."""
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
            anel.append(geo.vert(tuple(p), (0.60, 0.50, 0.44)))
        aneis.append(anel)
    for i in range(lados):
        j = (i + 1) % lados
        quad = [aneis[0][i], aneis[0][j], aneis[1][j], aneis[1][i]]
        uvs = [(i / lados, 0.0), (j / lados, 0.0),
               (j / lados, comp * 1.6), (i / lados, comp * 1.6)]
        geo.face(quad, uvs, 0)
    centro_fim = geo.vert(tuple(fim), (1.1, 1.0, 0.9))
    for i in range(lados):
        j = (i + 1) % lados
        tri = [centro_fim, aneis[1][i], aneis[1][j]]
        geo.face(tri, [(0.5, comp * 1.6), (i / lados, comp * 1.6),
                       (j / lados, comp * 1.6)], 0)


def frutinha(geo, centro, raio):
    """Octaedro achatado: 8 triangulos, le como baga facetada."""
    cx, cy, cz = centro
    topo = geo.vert((cx, cy, cz + raio * 0.72), (1.12, 0.50, 0.14))
    base = geo.vert((cx, cy, cz - raio * 0.8), (0.80, 0.34, 0.12))
    equador = []
    for i in range(4):
        ang = i * math.pi / 2 + 0.4
        equador.append(geo.vert(
            (cx + math.cos(ang) * raio, cy + math.sin(ang) * raio, cz),
            (1.05, 0.44, 0.13)))
    for i in range(4):
        j = (i + 1) % 4
        geo.face([topo, equador[i], equador[j]],
                 [(0.5, 1), (i / 4, 0.5), (j / 4, 0.5)], 0)
        geo.face([base, equador[j], equador[i]],
                 [(0.5, 0), (j / 4, 0.5), (i / 4, 0.5)], 0)


def construir(seed, escala, lod=False, meio=False):
    """Inteiro ou meio amontoado (estagio de coleta).

    Meio: altura ~55%, pegada ~88%, sem camada cheia, mais
    folhas secas, 2 galhos e 2 frutinhas — le como ja mexido.
    """
    rng = random.Random(seed + (500 if meio else 0))
    rx, ry = RAIO_X * escala[0], RAIO_Y * escala[1]
    altura = ALTURA * escala[2]
    if meio:
        rx, ry, altura = rx * 0.88, ry * 0.88, altura * 0.55
    desloc = (rng.uniform(0, 1), rng.uniform(0, 1))

    # --- Base de folhas (verde), 12 lados lobados ---
    g_base = mc.Geometria()
    if lod:
        niveis = [(0.0, 1.0), (altura * 0.48, 0.86),
                  (altura * 0.84, 0.50)]
        domo(g_base, (0, 0), rx, ry, niveis, 9, rng, desloc, 0.84)
    else:
        niveis = [(0.0, 1.0), (altura * 0.38, 0.90),
                  (altura * 0.72, 0.64)]
        domo(g_base, (0, 0), rx, ry, niveis, 12, rng, desloc, 0.84)

    # --- Camada superior + almofadas + abas que transbordam ---
    g_camada = mc.Geometria()
    centro_sup = (rng.uniform(-0.10, 0.10), rng.uniform(-0.08, 0.08))
    if lod:
        niveis_sup = [(altura * 0.34, 1.0), (altura * 0.88, 0.58)]
        domo(g_camada, centro_sup, rx * 0.66, ry * 0.66, niveis_sup,
             8, rng, desloc, 0.92, 0, fechar_base=False)
        n_almofadas, n_abas = 2, 6
    else:
        niveis_sup = [(altura * 0.30, 1.0), (altura * 0.66, 0.74),
                      (altura * 0.96, 0.40)]
        domo(g_camada, centro_sup, rx * 0.66, ry * 0.66, niveis_sup,
             10, rng, desloc, 0.92, 0, fechar_base=False)
        n_almofadas, n_abas = (2, 9) if meio else (3, 10)
    for k in range(n_almofadas):
        ang = rng.uniform(0, math.tau)
        frac = rng.uniform(0.40, 0.70)
        cx = math.cos(ang) * rx * frac
        cy = math.sin(ang) * ry * frac
        seca = (k == 0) if meio else (k == 1)
        almofada(g_camada, (cx, cy),
                 rng.uniform(0.14, 0.19) if seca
                 else rng.uniform(0.17, 0.24), rng,
                 (rng.uniform(0, 1), rng.uniform(0, 1)),
                 1 if seca else 0, rx, ry, altura)
    # Abas em volta toda, vies leve para a frente (+Y).
    for k in range(n_abas):
        ang = (k / n_abas) * math.tau + rng.uniform(-0.22, 0.22)
        seca = (k % 3 == 1) if meio else (k % 4 == 2)
        aba_folha(g_camada, ang, rng.uniform(0.50, 0.64),
                  rng.uniform(0.34, 0.46), rng.uniform(0.15, 0.21),
                  rng, (rng.uniform(0, 1), rng.uniform(0, 1)),
                  1 if seca else 0, rx, ry, altura)

    # --- Galhos grossos atravessando o monte ---
    g_galhos = mc.Geometria()
    n_galhos = 2 if (lod or meio) else 3
    for k in range(n_galhos):
        desvio = (rng.uniform(-0.55, 0.55) if k == 0 else
                  rng.choice((-1, 1)) * rng.uniform(0.7, 1.35))
        ang = math.pi / 2 + desvio
        dirx, diry = math.cos(ang), math.sin(ang)
        ini = (dirx * rx * 0.28, diry * ry * 0.28,
               altura_perfil(dirx * rx * 0.28, diry * ry * 0.28,
                             rx, ry, altura) - 0.035)
        fim = (dirx * rx * rng.uniform(0.98, 1.10),
               diry * ry * rng.uniform(0.98, 1.10),
               rng.uniform(0.028, 0.07))
        prisma(g_galhos, ini, fim, 0.058, 0.028)
        if k == 0 and not lod:
            meio_g = tuple(ini[i] + (fim[i] - ini[i]) * 0.62
                           for i in range(3))
            ponta = (meio_g[0] + diry * 0.22,
                     meio_g[1] - dirx * 0.22, meio_g[2] + 0.07)
            prisma(g_galhos, meio_g, ponta, 0.034, 0.017)

    # --- Frutinhas em cacho, vies para a frente ---
    g_frutas = mc.Geometria()
    if meio:
        cachos = [(rng.uniform(0.4, 2.2), 2)]
    elif lod:
        cachos = [(rng.uniform(0.3, 1.4), 2),
                  (rng.uniform(1.6, 2.8), 1)]
    else:
        cachos = [(rng.uniform(0.25, 1.3), 3),
                  (rng.uniform(1.7, 2.9), 2)]
    for ang_c, n in cachos:
        frac_c = rng.uniform(0.55, 0.76)
        cx = math.cos(ang_c) * rx * frac_c
        cy = math.sin(ang_c) * ry * frac_c
        for j in range(n):
            ox = cx + rng.uniform(-0.09, 0.09)
            oy = cy + rng.uniform(-0.08, 0.08)
            oz = altura_perfil(ox, oy, rx, ry, altura) + 0.01
            frutinha(g_frutas, (ox, oy, oz),
                     rng.uniform(0.075, 0.088))

    return [("BaseFolhas", g_base), ("CamadaSuperior", g_camada),
            ("Galhos", g_galhos), ("Frutinhas", g_frutas)]


def materiais():
    # Producao: sem imagens embutidas. O nome do material e o
    # destino; o Godot liga cada destino a celula do atlas
    # partilhado (shader amontoado_folhas.gdshader). A cor base
    # so serve de reserva se o shader nao carregar.
    return {
        "verde": mc.material("FolhasVerdes", cor=(0.30, 0.52, 0.22, 1)),
        "seca": mc.material("FolhasSecas", cor=(0.62, 0.44, 0.22, 1)),
        "galho": mc.material("Galho", cor=(0.38, 0.25, 0.15, 1),
                             rugosidade=0.9),
        "fruta": mc.material("Frutinha", cor=(0.92, 0.45, 0.12, 1),
                             rugosidade=0.65, especular=0.05),
    }


def montar(seed, escala, mats, lod=False, meio=False):
    partes = construir(seed, escala, lod, meio)
    mapa = {"BaseFolhas": [mats["verde"]],
            "CamadaSuperior": [mats["verde"], mats["seca"]],
            "Galhos": [mats["galho"]],
            "Frutinhas": [mats["fruta"]]}
    objetos = []
    tris_parte = {}
    for nome, geo in partes:
        objetos.append(mc.objeto(nome, geo, mapa[nome]))
        tris_parte[nome] = geo.tris()
    return objetos, tris_parte


def figura_escala():
    """Figura simples de 2,59 m para os renders (nao exporta)."""
    mat = mc.material("FiguraEscala", cor=(0.75, 0.75, 0.75, 1))
    pecas = [((1.55, 0, 1.30), (0.52, 0.30, 1.10)),   # tronco
             ((1.55, 0, 2.22), (0.55, 0.55, 0.74)),   # cabeca
             ((1.40, 0, 0.375), (0.20, 0.24, 0.75)),  # perna
             ((1.70, 0, 0.375), (0.20, 0.24, 0.75))]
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


def renderizar(objetos_modelo):
    cena = bpy.context.scene
    # Sem GPU/EGL neste ambiente: Cycles em CPU, poucas amostras.
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 24
    cena.cycles.use_denoising = False
    cena.render.resolution_x = 1000
    cena.render.resolution_y = 750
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
    # Chao claro so para o render.
    bpy.ops.mesh.primitive_plane_add(size=8, location=(0.4, 0, -0.001))
    chao = bpy.context.active_object
    chao.name = "ChaoRender"
    chao.data.materials.append(
        mc.material("Chao", cor=(0.82, 0.85, 0.78, 1)))
    figura = figura_escala()
    cam_data = bpy.data.cameras.new("CameraRender")
    cam_data.type = "ORTHO"
    cam = bpy.data.objects.new("CameraRender", cam_data)
    cena.collection.objects.link(cam)
    cena.camera = cam
    alvo = Vector((0.35, 0, 1.05))
    vistas = {
        "blender-frente": (Vector((0.35, 7, 1.05)), 4.6),
        "blender-lado": (Vector((7, 0, 1.05)), 4.6),
        "blender-tres-quartos": (Vector((4.6, 4.6, 3.9)), 4.3),
    }
    for nome, (pos, escala_orto) in vistas.items():
        cam.location = pos
        cam.rotation_euler = (alvo - pos).to_track_quat(
            "-Z", "Y").to_euler()
        cam_data.ortho_scale = escala_orto
        cena.render.filepath = os.path.join(BASE, nome + ".png")  # so com --render
        bpy.ops.render.render(write_still=True)
        print("render", nome)
    for obj in figura + [chao, cam, sol]:
        bpy.data.objects.remove(obj, do_unlink=True)


def main():
    mc.cena_limpa()
    mats = materiais()
    variantes = [(11, (1.0, 1.0, 1.0)),
                 (23, (0.94, 1.05, 0.92)),
                 (37, (1.06, 0.94, 1.03))]
    cartao = {"objeto": "Amontoado de folhas caidas",
              "classificacao": "organico repetido",
              "medidas_alvo_m": [1.8, 1.5, 0.55],
              "nino_m": 2.59, "orcamento_tris": 300,
              "variantes": []}
    for indice, (seed, escala) in enumerate(variantes, 1):
        for meio in (False, True):
         for lod in (False, True):
            objetos, tris_parte = montar(seed, escala, mats, lod, meio)
            mins, maxs = mc.dimensoes(objetos)
            dims = [round(maxs[i] - mins[i], 3) for i in range(3)]
            total = sum(tris_parte.values())
            nome = "amontoado_folhas_v%d%s%s.glb" % (
                indice, "_meio" if meio else "",
                "_lod" if lod else "")
            os.makedirs(SAIDA, exist_ok=True)
            tamanho = mc.exportar_glb(os.path.join(SAIDA, nome), objetos)
            print(nome, "tris", total, tris_parte,
                  "dims Blender xyz", dims, "bytes", tamanho)
            cartao["variantes"].append({
                "ficheiro": nome, "seed": seed, "lod": lod,
                "estagio": "meio" if meio else "inteiro",
                "triangulos": total, "tris_por_parte": tris_parte,
                "dimensoes_m": {"largura_x": dims[0],
                                "profundidade_y": dims[1],
                                "altura_z": dims[2]},
                "base_z": round(mins[2], 4), "bytes": tamanho})
            if indice == 1 and not lod and not meio and "--render" in sys.argv:
                renderizar(objetos)
            for obj in objetos:
                malha = obj.data
                bpy.data.objects.remove(obj, do_unlink=True)
                bpy.data.meshes.remove(malha)
    with open(os.path.join(BASE, "cartao_asset.json"), "w") as f:
        json.dump(cartao, f, indent=1, ensure_ascii=False)
    print("cartao_asset.json escrito")


if __name__ == "__main__":
    main()
