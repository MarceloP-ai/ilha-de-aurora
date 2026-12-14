"""Arvore da folha do Marcelo (390390_13_h8fq.png,
2026-12-14) -- teste de fidelidade, laboratorio.

Folha: FRONT/SIDE/BACK/3-4 ISOMETRIC/TOP + detalhe
do tronco. Copa voxel escalonada de aglomerados
arredondados com flores, tronco grosso com raizes
em degraus e galhos com duas lanternas (quadrada
grande a esquerda, redonda pequena a direita),
cogumelo vermelho na base, base octogonal de
maquete com relva sobre terra estratificada.

Abordagem: Blender por script (bpy), aglomerados
como pilhas de placas octogonais escalonadas
(leitura voxel da folha), texturas pixeladas da
paleta recortada da folha (extrair_texturas_arvore.py)
com UV por projecao mundial (pixel ~5 cm, como na
folha), destinos por material auditaveis. Copa e
lanternas com pivo proprio para o vento no lab.
Escala escolhida: 6,60 m de altura total (Nino
2,59 m fica sob os galhos), copa 5,48 m, base
octogonal 4,80 m. Frente para -Y no Blender
(+Z no Godot). Saida:
laboratorio_visual/ilha/arvore_glb/arvore.glb
(+ .blend). Producao intacta.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

RAIZ = os.path.abspath(sys.argv[-1])
SAIDA = os.path.join(RAIZ, "laboratorio_visual",
                     "ilha", "arvore_glb")
TEX = os.path.join(RAIZ, "materiais", "texturas")
os.makedirs(SAIDA, exist_ok=True)
rng = random.Random(20261214)

# Destinos de textura (material -> arquivo).
TEXTURAS = {
    "FolhaClara": "arvore_folha_clara.png",
    "FolhaMedia": "arvore_folha_media.png",
    "FolhaEscura": "arvore_folha_escura.png",
    "Casca": "arvore_casca.png",
    "Relva": "arvore_relva.png",
    "Terra": "arvore_terra.png",
}
# Materiais de cor (paleta medida da folha).
CORES = {
    "CascaEscura": (0.30, 0.19, 0.11, 1.0),
    "MetalLanterna": (0.16, 0.15, 0.16, 1.0),
    "VidroLanterna": (1.00, 0.72, 0.34, 1.0),
    "CogumeloVermelho": (0.78, 0.30, 0.24, 1.0),
    "CogumeloPe": (0.93, 0.87, 0.76, 1.0),
    "FlorRosa": (0.96, 0.62, 0.66, 1.0),
    "FlorCreme": (0.98, 0.90, 0.74, 1.0),
    "FlorVermelha": (0.85, 0.36, 0.34, 1.0),
    "FlorCentro": (0.98, 0.80, 0.36, 1.0),
    "Pedra": (0.62, 0.63, 0.60, 1.0),
    "RelvaEscura": (0.30, 0.48, 0.24, 1.0),
    "PortaMadeira": (0.55, 0.38, 0.24, 1.0),
    "NoEscuro": (0.13, 0.09, 0.06, 1.0),
}
MATERIAIS = {}
TILE = 2.4  # metros por repeticao da textura


def limpar():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for bloco in (bpy.data.meshes, bpy.data.materials,
                  bpy.data.cameras, bpy.data.lights):
        for item in list(bloco):
            if item.users == 0:
                bloco.remove(item)


def material(nome):
    if nome in MATERIAIS:
        return MATERIAIS[nome]
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.92
    if nome in TEXTURAS:
        tex = mat.node_tree.nodes.new(
            "ShaderNodeTexImage")
        tex.image = bpy.data.images.load(
            os.path.join(TEX, TEXTURAS[nome]))
        tex.interpolation = "Closest"  # pixel duro
        mat.node_tree.links.new(
            tex.outputs["Color"],
            bsdf.inputs["Base Color"])
    else:
        cor = CORES[nome]
        bsdf.inputs["Base Color"].default_value = (
            cor[0] ** 2.2, cor[1] ** 2.2,
            cor[2] ** 2.2, 1.0)
    if nome == "VidroLanterna":
        bsdf.inputs["Emission Color"].default_value = \
            (1.0, 0.42, 0.06, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 2.4
    if nome == "MetalLanterna":
        bsdf.inputs["Metallic"].default_value = 0.55
        bsdf.inputs["Roughness"].default_value = 0.5
    MATERIAIS[nome] = mat
    return mat


def uv_mundial(obj):
    """UV por projecao mundial no eixo dominante da
    face: pixel constante em todo o modelo."""
    malha = obj.data
    if not malha.uv_layers:
        malha.uv_layers.new(name="UVMap")
    uv = malha.uv_layers.active.data
    for poli in malha.polygons:
        n = poli.normal
        eixo = max(range(3), key=lambda i: abs(n[i]))
        for li in poli.loop_indices:
            v = malha.vertices[
                malha.loops[li].vertex_index].co
            if eixo == 2:
                uv[li].uv = (v.x / TILE, v.y / TILE)
            elif eixo == 1:
                uv[li].uv = (v.x / TILE, v.z / TILE)
            else:
                uv[li].uv = (v.y / TILE, v.z / TILE)


def _acabar(obj, mat_nome, bevel=0.0):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(
        location=True, rotation=True, scale=True)
    if bevel > 0:
        mod = obj.modifiers.new("bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(35)
        bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.data.materials.append(material(mat_nome))
    uv_mundial(obj)
    obj.select_set(False)
    return obj


def caixa(tamanho, pos, mat_nome, bevel=0.02, rot=None):
    bpy.ops.mesh.primitive_cube_add(location=pos)
    obj = bpy.context.active_object
    obj.dimensions = tamanho
    bevel = min(bevel, min(tamanho) * 0.32)
    if rot is not None:
        obj.rotation_euler = rot
    return _acabar(obj, mat_nome, bevel)


def placa(raio, altura, pos, mat_nome, lados=8,
          giro=math.radians(22.5), bevel=0.03, rot=None):
    """Placa poligonal (octogonal por defeito), eixo Z."""
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=lados, radius=raio, depth=altura,
        location=pos)
    obj = bpy.context.active_object
    obj.rotation_euler = rot if rot else (0, 0, giro)
    return _acabar(obj, mat_nome,
                   min(bevel, altura * 0.32, raio * 0.32))


def viga(p1, p2, espessura, mat_nome, bevel=0.02):
    """Caixa orientada entre dois pontos (galhos)."""
    p1, p2 = Vector(p1), Vector(p2)
    meio = (p1 + p2) / 2
    direcao = p2 - p1
    bpy.ops.mesh.primitive_cube_add(location=meio)
    obj = bpy.context.active_object
    obj.dimensions = (espessura, espessura,
                      direcao.length)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Vector(
        (0, 0, 1)).rotation_difference(
            direcao.normalized())
    return _acabar(obj, mat_nome, bevel)


def cone(raio, altura, pos, mat_nome, lados=8,
         rot=None, bevel=0.0):
    bpy.ops.mesh.primitive_cone_add(
        vertices=lados, radius1=raio, radius2=0.02,
        depth=altura, location=pos)
    obj = bpy.context.active_object
    if rot is not None:
        obj.rotation_euler = rot
    return _acabar(obj, mat_nome, bevel)


def juntar(pecas, nome, pivo=None):
    bpy.ops.object.select_all(action="DESELECT")
    for p in pecas:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = nome
    if pivo is not None:
        # Geometria em coordenadas mundiais; desloca a
        # malha para o pivo virar a origem do objeto.
        obj.data.transform(Matrix.Translation(
            (-pivo[0], -pivo[1], -pivo[2])))
        obj.location = pivo
    return obj


def vazio(nome, pos):
    obj = bpy.data.objects.new(nome, None)
    obj.location = pos
    bpy.context.collection.objects.link(obj)
    return obj


# ---------------------------------------------------------------- base
def base():
    pecas = []
    # Terra estratificada + relva por cima (folha:
    # base octogonal de maquete, relva sobre terra).
    pecas.append(placa(2.40, 0.42, (0, 0, 0.21),
                       "Terra", bevel=0.04))
    pecas.append(placa(2.30, 0.14, (0, 0, 0.45),
                       "RelvaEscura", bevel=0.03))
    pecas.append(placa(2.24, 0.10, (0, 0, 0.50),
                       "Relva", bevel=0.03))
    # Manchas de terra e pedras na relva (iso da folha).
    for ang, dist, tam in [(0.6, 1.55, 0.42),
                           (2.4, 1.70, 0.36),
                           (3.8, 1.45, 0.40),
                           (5.3, 1.75, 0.34)]:
        pecas.append(placa(
            tam, 0.035,
            (math.cos(ang) * dist, math.sin(ang) * dist,
             0.555), "Terra", lados=8, bevel=0.01))
    for ang, dist in [(1.2, 1.85), (2.9, 1.95),
                      (4.6, 1.80), (5.9, 1.60)]:
        pecas.append(caixa(
            (0.30, 0.24, 0.07),
            (math.cos(ang) * dist, math.sin(ang) * dist,
             0.58), "Pedra", bevel=0.03,
            rot=(0, 0, ang)))
    # Tufos de relva.
    for i in range(26):
        ang = rng.uniform(0, math.tau)
        dist = rng.uniform(0.95, 2.05)
        x, y = math.cos(ang) * dist, math.sin(ang) * dist
        pecas.append(cone(0.09, 0.20, (x, y, 0.63),
                          "RelvaEscura", lados=6))
    return juntar(pecas, "Base")


# ---------------------------------------------------------------- tronco
def tronco():
    pecas = []
    # Tronco grosso afunilado, ligeira curva.
    segmentos = 7
    for i in range(segmentos):
        t = i / (segmentos - 1)
        z = 0.55 + t * 2.85
        raio = 0.78 - 0.36 * t
        x = 0.05 * math.sin(t * 2.2)
        pecas.append(placa(raio, 0.64, (x, 0, z),
                           "Casca", bevel=0.05))
    # Raizes em degraus (8 direcoes; frente maiores).
    for k in range(8):
        ang = k * math.tau / 8 + math.radians(22.5)
        frente = 1.18 if math.sin(ang) < -0.3 else 1.0
        for passo in range(3):
            dist = (0.62 + passo * 0.34) * frente
            altura = 0.42 - passo * 0.13
            larg = 0.34 - passo * 0.06
            pecas.append(caixa(
                (0.46, larg, altura),
                (math.cos(ang) * dist,
                 math.sin(ang) * dist,
                 0.50 + altura / 2 - 0.04),
                "Casca", bevel=0.04, rot=(0, 0, ang)))
    # Galhos laterais que seguram as lanternas.
    for lado in (-1, 1):
        pecas.append(viga((lado * 0.28, -0.04, 2.58),
                          (lado * 0.92, -0.08, 2.86),
                          0.24, "Casca"))
        pecas.append(viga((lado * 0.92, -0.08, 2.86),
                          (lado * 1.38, -0.10, 3.00),
                          0.17, "Casca"))
        # Galho que sobe para dentro da copa.
        pecas.append(viga((lado * 0.85, -0.05, 2.82),
                          (lado * 1.45, -0.55, 3.85),
                          0.15, "Casca"))
        # Galhos traseiros.
        pecas.append(viga((lado * 0.25, 0.25, 2.75),
                          (lado * 1.05, 0.95, 3.70),
                          0.16, "Casca"))
    pecas.append(viga((0, 0, 3.30), (0, -0.65, 4.15),
                      0.20, "Casca"))
    pecas.append(viga((0, 0, 3.30), (0, 0.65, 4.15),
                      0.20, "Casca"))
    # No escuro na frente do tronco (vista FRONT).
    pecas.append(placa(0.10, 0.07, (0.14, -0.52, 2.02),
                       "NoEscuro", lados=8, bevel=0.02,
                       rot=(math.radians(90), 0, 0)))
    # Portinha na base, lado leste (vista SIDE).
    pecas.append(caixa((0.07, 0.46, 0.78),
                       (0.60, 0.0, 0.98),
                       "PortaMadeira", bevel=0.02))
    pecas.append(caixa((0.09, 0.54, 0.08),
                       (0.60, 0.0, 1.40),
                       "CascaEscura", bevel=0.02))
    pecas.append(caixa((0.06, 0.07, 0.07),
                       (0.65, -0.15, 0.98),
                       "MetalLanterna", bevel=0.02))
    return juntar(pecas, "Tronco")


# ---------------------------------------------------------------- copa
AGLOMERADOS = [
    # (x, y, z centro, raio, meia-altura)
    (0.00, 0.00, 5.05, 1.52, 1.55),    # principal
    (0.00, -1.38, 4.15, 1.26, 1.08),   # frente centro
    (0.00, 1.28, 4.45, 1.22, 1.05),    # tras centro
    (-1.68, 0.00, 4.25, 1.14, 1.00),   # esquerda
    (1.68, 0.00, 4.25, 1.14, 1.00),    # direita
    (-1.32, -1.05, 3.80, 0.94, 0.86),  # frente-esq
    (1.32, -1.05, 3.80, 0.94, 0.86),   # frente-dir
    (-1.28, 1.02, 4.08, 0.96, 0.88),   # tras-esq
    (1.28, 1.02, 4.08, 0.96, 0.88),    # tras-dir
    (0.00, -0.72, 5.55, 1.08, 0.95),   # topo frente
    (0.00, 0.72, 5.55, 1.05, 0.95),    # topo tras
]


def perfil(t):
    """Raio relativo da camada (t em -1..1)."""
    return math.sqrt(max(0.05, 1.0 - 0.72 * t * t))


def copa():
    pecas = []
    passo = 0.25  # degrau voxel da folha
    for (cx, cy, cz, raio, meia) in AGLOMERADOS:
        camadas = max(5, round(2 * meia / passo))
        for i in range(camadas):
            t = (i + 0.5) / camadas * 2 - 1
            z = cz + t * meia
            r = raio * perfil(t)
            if t < -0.38:
                mat = "FolhaEscura"
            elif t > 0.38:
                mat = "FolhaClara"
            else:
                mat = "FolhaMedia"
            giro = math.radians(22.5) + \
                (math.radians(6) if i % 2 else 0.0)
            pecas.append(placa(r, passo + 0.015,
                               (cx, cy, z), mat,
                               giro=giro, bevel=0.035))
    return juntar(pecas, "CopaFolhas",
                  pivo=(0, 0, 3.10))


def flores():
    """Flores pequenas na superficie dos aglomerados
    (rosa/creme/vermelha, como na folha)."""
    pecas = []
    cores = ["FlorRosa", "FlorCreme", "FlorVermelha",
             "FlorRosa", "FlorCreme"]
    for n in range(30):
        cx, cy, cz, raio, meia = AGLOMERADOS[
            rng.randrange(len(AGLOMERADOS))]
        ang = rng.uniform(0, math.tau)
        t = rng.uniform(-0.55, 0.75)
        r = raio * perfil(t) + 0.015
        centro = Vector((cx + math.cos(ang) * r,
                         cy + math.sin(ang) * r,
                         cz + t * meia))
        fora = Vector((math.cos(ang), math.sin(ang),
                       0.25)).normalized()
        tang = Vector((-math.sin(ang), math.cos(ang), 0))
        cima = fora.cross(tang).normalized()
        cor = cores[n % len(cores)]
        # Centro amarelo + 4 petalas no plano tangente.
        pecas.append(caixa((0.055, 0.055, 0.04),
                           tuple(centro + fora * 0.02),
                           "FlorCentro", bevel=0.0,
                           rot=_rot_de_fora(fora)))
        for d in (tang, -tang, cima, -cima):
            pecas.append(caixa(
                (0.075, 0.075, 0.035),
                tuple(centro + d * 0.075),
                cor, bevel=0.0,
                rot=_rot_de_fora(fora)))
    return juntar(pecas, "CopaFlores", pivo=(0, 0, 3.10))


def _rot_de_fora(fora):
    q = Vector((0, 0, 1)).rotation_difference(fora)
    return q.to_euler()


# ---------------------------------------------------------------- lanternas
def lanterna_quadrada(pivo):
    """Lanterna grande quadrada (esquerda na folha)."""
    x, y, z = pivo
    pecas = []
    # Corrente: elos alternados.
    for i in range(3):
        bpy.ops.mesh.primitive_torus_add(
            major_radius=0.045, minor_radius=0.014,
            major_segments=8, minor_segments=5,
            location=(x, y, z - 0.06 - i * 0.085))
        elo = bpy.context.active_object
        elo.rotation_euler = (0, math.radians(90 * (i % 2)),
                              0)
        pecas.append(_acabar(elo, "MetalLanterna"))
    topo = z - 0.34
    pecas.append(cone(0.24, 0.18, (x, y, topo),
                      "MetalLanterna", lados=4,
                      rot=(0, 0, math.radians(45))))
    pecas.append(caixa((0.30, 0.30, 0.06),
                       (x, y, topo - 0.11),
                       "MetalLanterna", bevel=0.015))
    pecas.append(caixa((0.25, 0.25, 0.34),
                       (x, y, topo - 0.31),
                       "VidroLanterna", bevel=0.03))
    for sx in (-1, 1):
        for sy in (-1, 1):
            pecas.append(caixa(
                (0.045, 0.045, 0.38),
                (x + sx * 0.135, y + sy * 0.135,
                 topo - 0.31), "MetalLanterna",
                bevel=0.01))
    pecas.append(caixa((0.30, 0.30, 0.06),
                       (x, y, topo - 0.51),
                       "MetalLanterna", bevel=0.015))
    pecas.append(caixa((0.10, 0.10, 0.08),
                       (x, y, topo - 0.58),
                       "MetalLanterna", bevel=0.02))
    return juntar(pecas, "LanternaEsqMalha", pivo=pivo)


def lanterna_redonda(pivo):
    """Lanterna pequena redonda (direita na folha)."""
    x, y, z = pivo
    pecas = []
    for i in range(2):
        bpy.ops.mesh.primitive_torus_add(
            major_radius=0.04, minor_radius=0.013,
            major_segments=8, minor_segments=5,
            location=(x, y, z - 0.05 - i * 0.08))
        elo = bpy.context.active_object
        elo.rotation_euler = (0, math.radians(90 * (i % 2)),
                              0)
        pecas.append(_acabar(elo, "MetalLanterna"))
    topo = z - 0.24
    pecas.append(cone(0.17, 0.14, (x, y, topo),
                      "MetalLanterna", lados=8))
    # Corpo redondo escalonado emissivo.
    for i, r in enumerate((0.115, 0.155, 0.165,
                           0.14, 0.10)):
        pecas.append(placa(r, 0.085,
                           (x, y, topo - 0.12 - i * 0.082),
                           "VidroLanterna", bevel=0.02))
    pecas.append(caixa((0.09, 0.09, 0.09),
                       (x, y, topo - 0.58),
                       "MetalLanterna", bevel=0.02))
    return juntar(pecas, "LanternaDirMalha", pivo=pivo)


# ---------------------------------------------------------------- cogumelo
def cogumelo():
    # Frente-direita da base (FRONT; na vista BACK
    # aparece a esquerda, como na folha).
    x, y = 1.42, -1.05
    pecas = []
    pecas.append(placa(0.11, 0.34, (x, y, 0.72),
                       "CogumeloPe", bevel=0.03))
    for i, r in enumerate((0.30, 0.27, 0.20, 0.12)):
        pecas.append(placa(r, 0.11,
                           (x, y, 0.93 + i * 0.10),
                           "CogumeloVermelho",
                           bevel=0.03))
    for dx, dy, dz in [(0.12, -0.10, 1.16),
                       (-0.14, -0.06, 1.10),
                       (0.02, -0.20, 1.04),
                       (-0.05, 0.12, 1.20)]:
        pecas.append(caixa((0.07, 0.07, 0.04),
                           (x + dx, y + dy, dz),
                           "FlorCreme", bevel=0.015))
    return juntar(pecas, "Cogumelo")


def colisao():
    pecas = [placa(0.62, 3.1, (0, 0, 1.95),
                   "Casca", bevel=0.0)]
    juntar(pecas, "Tronco-colonly")
    pecas = [placa(2.36, 0.52, (0, 0, 0.26),
                   "Terra", bevel=0.0)]
    juntar(pecas, "Base-colonly")


def metricas():
    mins = Vector((1e9, 1e9, 1e9))
    maxs = Vector((-1e9, -1e9, -1e9))
    tris = 0
    for obj in bpy.data.objects:
        if obj.type != "MESH" or \
                obj.name.endswith("-colonly"):
            continue
        tris += sum(len(p.vertices) - 2
                    for p in obj.data.polygons)
        for canto in obj.bound_box:
            mundo = obj.matrix_world @ Vector(canto)
            for i in range(3):
                mins[i] = min(mins[i], mundo[i])
                maxs[i] = max(maxs[i], mundo[i])
    print("METRICAS arvore: min", tuple(mins),
          "max", tuple(maxs),
          "tamanho", tuple(maxs - mins),
          "triangulos", tris)


def main():
    limpar()
    base()
    tronco()
    copa_no = vazio("Copa", (0, 0, 3.10))
    folhas = copa()
    flores_obj = flores()
    for filho in (folhas, flores_obj):
        filho.parent = copa_no
        filho.matrix_parent_inverse = \
            copa_no.matrix_world.inverted()
    esq = vazio("LanternaEsq", (-1.38, -0.10, 3.00))
    malha_esq = lanterna_quadrada((-1.38, -0.10, 3.00))
    malha_esq.parent = esq
    malha_esq.matrix_parent_inverse = \
        esq.matrix_world.inverted()
    dir_ = vazio("LanternaDir", (1.38, -0.10, 3.00))
    malha_dir = lanterna_redonda((1.38, -0.10, 3.00))
    malha_dir.parent = dir_
    malha_dir.matrix_parent_inverse = \
        dir_.matrix_world.inverted()
    cogumelo()
    colisao()
    metricas()
    glb = os.path.join(SAIDA, "arvore.glb")
    bpy.ops.export_scene.gltf(
        filepath=glb, export_format="GLB",
        export_apply=True, export_yup=True)
    blend = os.path.join(SAIDA, "arvore.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    print("GLB", glb, os.path.getsize(glb))
    print("BLEND", blend, os.path.getsize(blend))


if __name__ == "__main__":
    main()
