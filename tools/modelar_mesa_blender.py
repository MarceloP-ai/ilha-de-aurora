"""Mesa de trabalho da folha corrigida do Marcelo
(390766_17_dnli.png, 2026-12-14) -- laboratorio.

Folha: FRONT/SIDE/BACK/TOP + 3/4 isometrico,
partes e pivos nomeados, 5 amostras de textura.
Medidas: 2,40 x 1,30 m, altura total 2,20 m,
tampo a 1,30 m (cintura do Nino ~2,59 m).
Estrutura reta/montavel: construida peca por peca
no Blender (bpy) e exportada em GLB. Partes com
pivo proprio: Gaveta (deslizante), MorsaManivela
(giratoria) e Bolsa (oscila). Texturas extraidas
das amostras (extrair_texturas_mesa.py), destinos
por material auditaveis: madeira clara no tampo/
painel/gaveta, madeira escura na estrutura, corda
nas amarracoes, tecido na bolsa, metal de
brinquedo na morsa e cabecas das ferramentas.
Frente para -Y no Blender (+Z no Godot). Saida:
laboratorio_visual/ilha/mesa_glb/mesa.glb (+blend).
Producao intacta.
"""
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector

RAIZ = os.path.abspath(sys.argv[-1])
SAIDA = os.path.join(RAIZ, "laboratorio_visual",
                     "ilha", "mesa_glb")
TEX = os.path.join(RAIZ, "materiais", "texturas")
os.makedirs(SAIDA, exist_ok=True)

TEXTURAS = {
    "MadeiraClara": "mesa_madeira_clara.png",
    "MadeiraEscura": "mesa_madeira_escura.png",
    "Corda": "mesa_corda.png",
    "Tecido": "mesa_tecido.png",
    "MetalBrinquedo": "mesa_metal.png",
}
# Metros por repeticao da textura, por material.
TILES = {"MadeiraClara": 0.85, "MadeiraEscura": 0.85,
         "Corda": 0.30, "Tecido": 0.55,
         "MetalBrinquedo": 0.55}
CORES = {
    "MetalEscuro": (0.28, 0.33, 0.38, 1.0),
    "Vermelho": (0.78, 0.26, 0.20, 1.0),
    "CaboEscuro": (0.36, 0.23, 0.14, 1.0),
    "FuroPainel": (0.30, 0.20, 0.12, 1.0),
    "InteriorEscuro": (0.24, 0.16, 0.10, 1.0),
    "TecidoBege": (0.72, 0.60, 0.42, 1.0),
    "Sulco": (0.42, 0.28, 0.16, 1.0),
}
MATERIAIS = {}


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
    bsdf.inputs["Roughness"].default_value = 0.9
    if nome in TEXTURAS:
        tex = mat.node_tree.nodes.new(
            "ShaderNodeTexImage")
        tex.image = bpy.data.images.load(
            os.path.join(TEX, TEXTURAS[nome]))
        tex.interpolation = "Closest"
        mat.node_tree.links.new(
            tex.outputs["Color"],
            bsdf.inputs["Base Color"])
    else:
        cor = CORES[nome]
        bsdf.inputs["Base Color"].default_value = (
            cor[0] ** 2.2, cor[1] ** 2.2,
            cor[2] ** 2.2, 1.0)
    if nome == "MetalBrinquedo":
        bsdf.inputs["Metallic"].default_value = 0.35
        bsdf.inputs["Roughness"].default_value = 0.45
    if nome == "MetalEscuro":
        bsdf.inputs["Metallic"].default_value = 0.5
        bsdf.inputs["Roughness"].default_value = 0.5
    MATERIAIS[nome] = mat
    return mat


def uv_mundial(obj, mat_nome):
    tile = TILES.get(mat_nome, 0.85)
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
                uv[li].uv = (v.x / tile, v.y / tile)
            elif eixo == 1:
                uv[li].uv = (v.x / tile, v.z / tile)
            else:
                uv[li].uv = (v.y / tile, v.z / tile)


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
    uv_mundial(obj, mat_nome)
    obj.select_set(False)
    return obj


def caixa(tamanho, pos, mat_nome, bevel=0.018,
          rot=None):
    bpy.ops.mesh.primitive_cube_add(location=pos)
    obj = bpy.context.active_object
    obj.dimensions = tamanho
    bevel = min(bevel, min(tamanho) * 0.32)
    if rot is not None:
        obj.rotation_euler = rot
    return _acabar(obj, mat_nome, bevel)


def cilindro(raio, altura, pos, mat_nome, lados=14,
             rot=None, bevel=0.008):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=lados, radius=raio, depth=altura,
        location=pos)
    obj = bpy.context.active_object
    if rot is not None:
        obj.rotation_euler = rot
    return _acabar(obj, mat_nome,
                   min(bevel, altura * 0.3, raio * 0.3))


def esfera(raio, pos, mat_nome, escala=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=14, ring_count=10, radius=raio,
        location=pos)
    obj = bpy.context.active_object
    obj.scale = escala
    return _acabar(obj, mat_nome, 0.0)


def toro(raio, tubo, pos, mat_nome, rot=None):
    bpy.ops.mesh.primitive_torus_add(
        major_segments=20, minor_segments=8,
        major_radius=raio, minor_radius=tubo,
        location=pos)
    obj = bpy.context.active_object
    if rot is not None:
        obj.rotation_euler = rot
    return _acabar(obj, mat_nome, 0.0)


def viga(p1, p2, espessura, mat_nome, bevel=0.015):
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


def prisma(pontos_xz, y0, y1, mat_nome):
    """Extrusao de poligono XZ entre y0 e y1 (serra)."""
    n = len(pontos_xz)
    verts = [(x, y0, z) for x, z in pontos_xz] + \
            [(x, y1, z) for x, z in pontos_xz]
    faces = [tuple(range(n - 1, -1, -1)),
             tuple(range(n, 2 * n))]
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, n + j, n + i))
    malha = bpy.data.meshes.new("prisma")
    malha.from_pydata(verts, [], faces)
    malha.update()
    obj = bpy.data.objects.new("prisma", malha)
    bpy.context.collection.objects.link(obj)
    return _acabar(obj, mat_nome, 0.0)


def juntar(pecas, nome, pivo=None):
    bpy.ops.object.select_all(action="DESELECT")
    for p in pecas:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = nome
    if pivo is not None:
        obj.data.transform(Matrix.Translation(
            (-pivo[0], -pivo[1], -pivo[2])))
        obj.location = pivo
    return obj


def vazio(nome, pos):
    obj = bpy.data.objects.new(nome, None)
    obj.location = pos
    bpy.context.collection.objects.link(obj)
    return obj


def aparentar(filho, pai):
    filho.parent = pai
    # Inversa deterministica (matrix_world do vazio
    # recem-criado pode ainda ser identidade).
    filho.matrix_parent_inverse = Matrix.Translation(
        (-pai.location.x, -pai.location.y,
         -pai.location.z))


# ------------------------------------------------ estrutura
def estrutura():
    p = []
    # 4 pernas grossas; as traseiras sobem ate 2,20
    # como montantes do painel (folha FRONT/BACK).
    for lado in (-1, 1):
        p.append(caixa((0.22, 0.22, 1.16),
                       (lado * 0.98, -0.42, 0.58),
                       "MadeiraEscura", bevel=0.025))
        p.append(caixa((0.22, 0.22, 2.20),
                       (lado * 0.98, 0.48, 1.10),
                       "MadeiraEscura", bevel=0.025))
        # Travessa lateral baixa + X lateral (SIDE).
        p.append(caixa((0.14, 0.90, 0.16),
                       (lado * 0.98, 0.03, 0.30),
                       "MadeiraEscura"))
        p.append(viga((lado * 0.98, -0.38, 0.40),
                      (lado * 0.98, 0.42, 1.08), 0.11,
                      "MadeiraEscura"))
        p.append(viga((lado * 0.98, 0.42, 0.40),
                      (lado * 0.98, -0.38, 1.08), 0.11,
                      "MadeiraEscura"))
        # Parafusos de metal nos montantes.
        for z in (1.55, 2.05):
            p.append(cilindro(
                0.028, 0.03, (lado * 0.98, 0.355, z),
                "MetalBrinquedo",
                rot=(math.pi / 2, 0, 0)))
    # Prateleira inferior de tabuas.
    for i in range(4):
        p.append(caixa((1.78, 0.20, 0.07),
                       (0, -0.33 + i * 0.24, 0.34),
                       "MadeiraClara"))
    # Saias sob o tampo: tras/lados inteiras; na
    # frente so moldura (gaveta + nicho abertos).
    p.append(caixa((1.96, 0.10, 0.07),
                   (0, -0.55, 1.125), "MadeiraEscura"))
    p.append(caixa((1.96, 0.10, 0.07),
                   (0, -0.55, 0.875), "MadeiraEscura"))
    p.append(caixa((1.96, 0.10, 0.30),
                   (0, 0.55, 1.01), "MadeiraEscura"))
    for lado in (-1, 1):
        p.append(caixa((0.10, 1.00, 0.30),
                       (lado * 0.98, 0, 1.01),
                       "MadeiraEscura"))
    # Nicho aberto a esquerda da gaveta (FRONT):
    # fundo escuro recuado + divisoria.
    p.append(caixa((0.84, 0.05, 0.26),
                   (-0.45, 0.30, 1.01),
                   "InteriorEscuro", bevel=0.0))
    p.append(caixa((0.06, 0.85, 0.28),
                   (-0.01, -0.12, 1.01),
                   "MadeiraEscura"))
    p.append(caixa((0.84, 0.85, 0.05),
                   (-0.45, -0.12, 0.885),
                   "MadeiraEscura"))
    return juntar(p, "Estrutura")


# ------------------------------------------------ tampo
def tampo():
    p = [caixa((2.40, 1.30, 0.14), (0, 0, 1.23),
               "MadeiraClara", bevel=0.03)]
    # Sulcos das tabuas do tampo (TOP).
    for y in (-0.325, 0.0, 0.325):
        p.append(caixa((2.34, 0.025, 0.012),
                       (0, y, 1.302), "Sulco",
                       bevel=0.0))
    # Caixa de ferramentas sobre o tampo (direita,
    # junto ao painel): paredes + ferramentas.
    cx, cy = 0.62, 0.30
    p.append(caixa((0.62, 0.30, 0.05),
                   (cx, cy, 1.325), "MadeiraEscura"))
    p.append(caixa((0.62, 0.05, 0.20),
                   (cx, cy - 0.125, 1.40),
                   "MadeiraEscura"))
    p.append(caixa((0.62, 0.05, 0.20),
                   (cx, cy + 0.125, 1.40),
                   "MadeiraEscura"))
    for lado in (-1, 1):
        p.append(caixa((0.05, 0.30, 0.20),
                       (cx + lado * 0.285, cy, 1.40),
                       "MadeiraEscura"))
    for dx, cor, incl in [(-0.18, "Vermelho", 0.25),
                          (-0.02, "CaboEscuro", -0.15),
                          (0.15, "MetalEscuro", 0.35)]:
        p.append(cilindro(
            0.028, 0.34, (cx + dx, cy, 1.52), cor,
            rot=(incl, 0, incl * 0.6)))
    return juntar(p, "Tampo")


# ------------------------------------------------ painel
def martelo(p, x):
    p.append(cilindro(0.032, 0.42, (x, 0.40, 1.76),
                      "CaboEscuro"))
    p.append(caixa((0.20, 0.07, 0.09),
                   (x - 0.02, 0.40, 2.00),
                   "MetalBrinquedo", bevel=0.02))
    p.append(caixa((0.07, 0.07, 0.12),
                   (x + 0.10, 0.40, 1.97),
                   "MetalBrinquedo", bevel=0.02,
                   rot=(0, 0.5, 0)))


def painel():
    p = []
    # Painel perfurado entre os montantes + travessas.
    p.append(caixa((1.78, 0.08, 0.78),
                   (0, 0.48, 1.76), "MadeiraClara",
                   bevel=0.02))
    p.append(caixa((1.96, 0.12, 0.14),
                   (0, 0.48, 2.13), "MadeiraEscura"))
    p.append(caixa((1.96, 0.12, 0.12),
                   (0, 0.48, 1.40), "MadeiraEscura"))
    # Furos do painel (grelha de discos escuros).
    for ix in range(13):
        for iz in range(5):
            p.append(cilindro(
                0.016, 0.10,
                (-0.78 + ix * 0.13, 0.48,
                 1.52 + iz * 0.13),
                "FuroPainel", lados=8,
                rot=(math.pi / 2, 0, 0), bevel=0.0))
    # Ferramentas penduradas (simplificadas, legiveis).
    martelo(p, -0.70)
    martelo(p, -0.38)
    # Chave inglesa.
    p.append(caixa((0.07, 0.045, 0.34),
                   (-0.06, 0.40, 1.76),
                   "MetalBrinquedo", bevel=0.02))
    p.append(cilindro(0.075, 0.045, (-0.06, 0.40, 1.98),
                      "MetalBrinquedo",
                      rot=(math.pi / 2, 0, 0)))
    p.append(caixa((0.07, 0.05, 0.09),
                   (-0.02, 0.40, 2.03), "FuroPainel",
                   bevel=0.0, rot=(0, 0, 0.6)))
    # Chave de fenda vermelha.
    p.append(cilindro(0.042, 0.20, (0.22, 0.40, 1.92),
                      "Vermelho"))
    p.append(cilindro(0.016, 0.24, (0.22, 0.40, 1.70),
                      "MetalBrinquedo"))
    # Serrote: lamina trapezoidal + cabo.
    p.append(prisma([(0.42, 1.60), (0.70, 1.66),
                     (0.70, 2.02), (0.42, 1.98)],
                    0.385, 0.415, "MetalBrinquedo"))
    p.append(caixa((0.10, 0.06, 0.26),
                   (0.76, 0.40, 1.92), "CaboEscuro",
                   bevel=0.025))
    return juntar(p, "PainelFerramentas")


# ------------------------------------------------ gaveta
def gaveta():
    pivo = (0.45, -0.58, 1.01)
    p = []
    # Frente da gaveta + puxador de metal.
    p.append(caixa((0.86, 0.06, 0.26),
                   (0.45, -0.58, 1.01), "MadeiraClara",
                   bevel=0.02))
    p.append(cilindro(0.022, 0.30, (0.45, -0.66, 1.01),
                      "MetalBrinquedo",
                      rot=(0, math.pi / 2, 0)))
    for lado in (-1, 1):
        p.append(cilindro(
            0.018, 0.07, (0.45 + lado * 0.13, -0.625,
                          1.01), "MetalEscuro",
            rot=(math.pi / 2, 0, 0)))
    # Caixa da gaveta (fundo + laterais + tras).
    p.append(caixa((0.78, 0.80, 0.04),
                   (0.45, -0.15, 0.90), "MadeiraClara"))
    for lado in (-1, 1):
        p.append(caixa((0.04, 0.80, 0.20),
                       (0.45 + lado * 0.39, -0.15, 1.00),
                       "MadeiraClara"))
    p.append(caixa((0.78, 0.04, 0.20),
                   (0.45, 0.24, 1.00), "MadeiraClara"))
    return juntar(p, "GavetaMalha", pivo=pivo), pivo


# ------------------------------------------------ morsa
def morsa():
    p = []
    x = -0.85
    # Base aparafusada ao tampo + corpo.
    p.append(caixa((0.42, 0.52, 0.07),
                   (x, -0.32, 1.335), "MetalEscuro",
                   bevel=0.02))
    p.append(caixa((0.26, 0.56, 0.16),
                   (x, -0.30, 1.45), "MetalBrinquedo",
                   bevel=0.03))
    # Mandibula fixa (tras) e movel (frente).
    p.append(caixa((0.34, 0.12, 0.30),
                   (x, -0.10, 1.58), "MetalBrinquedo",
                   bevel=0.025))
    p.append(caixa((0.34, 0.12, 0.30),
                   (x, -0.42, 1.58), "MetalBrinquedo",
                   bevel=0.025))
    for y in (-0.175, -0.345):
        p.append(caixa((0.36, 0.035, 0.16),
                       (x, y, 1.66), "MetalEscuro",
                       bevel=0.01))
    # Fuso ate a manivela.
    p.append(cilindro(0.045, 0.34, (x, -0.60, 1.46),
                      "MetalEscuro",
                      rot=(math.pi / 2, 0, 0)))
    return juntar(p, "Morsa")


def manivela():
    pivo = (-0.85, -0.78, 1.46)
    p = [cilindro(0.075, 0.12, pivo, "MetalBrinquedo",
                  rot=(math.pi / 2, 0, 0)),
         cilindro(0.024, 0.56, pivo, "MetalEscuro",
                  rot=(0, math.pi / 2, 0))]
    for lado in (-1, 1):
        p.append(esfera(0.045,
                        (pivo[0] + lado * 0.29,
                         pivo[1], pivo[2]),
                        "CaboEscuro"))
    return juntar(p, "MorsaManivelaMalha",
                  pivo=pivo), pivo


# ------------------------------------------------ bolsa/corda
def bolsa():
    pivo = (1.24, 0.02, 1.20)
    p = []
    # Alca de corda ate o gancho lateral.
    p.append(toro(0.09, 0.022, (1.24, 0.02, 1.14),
                  "Corda", rot=(0, math.pi / 2, 0)))
    # Corpo de tecido bege + aba azul de tecido.
    p.append(caixa((0.17, 0.34, 0.42),
                   (1.30, 0.02, 0.82), "TecidoBege",
                   bevel=0.05))
    p.append(caixa((0.19, 0.36, 0.20),
                   (1.30, 0.02, 1.00), "Tecido",
                   bevel=0.045))
    p.append(cilindro(0.03, 0.03, (1.405, 0.02, 0.96),
                      "MetalBrinquedo",
                      rot=(0, math.pi / 2, 0)))
    return juntar(p, "BolsaMalha", pivo=pivo), pivo


def corda():
    p = []
    # Rolo de corda pendurado no montante direito
    # (SIDE/BACK da folha) + ponta solta.
    for i in range(4):
        p.append(toro(0.13 - i * 0.008, 0.030,
                      (1.16, 0.48, 1.78 - i * 0.055),
                      "Corda", rot=(0, math.pi / 2, 0)))
    p.append(toro(0.085, 0.026, (1.16, 0.48, 1.42),
                  "Corda", rot=(0, math.pi / 2, 0)))
    p.append(cilindro(0.024, 0.30, (1.16, 0.48, 1.22),
                      "Corda"))
    # Amarracoes nas juncoes das pernas dianteiras.
    for lado in (-1, 1):
        for i in range(3):
            p.append(toro(
                0.155, 0.026,
                (lado * 0.98, -0.42, 1.06 - i * 0.055),
                "Corda"))
    return juntar(p, "AmarracoesCorda")


def colisao():
    juntar([caixa((2.30, 1.20, 1.30), (0, 0, 0.65),
                  "MadeiraEscura", bevel=0.0)],
           "Corpo-colonly")
    juntar([caixa((2.10, 0.24, 0.95), (0, 0.48, 1.72),
                  "MadeiraEscura", bevel=0.0)],
           "Painel-colonly")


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
    print("METRICAS mesa: min", tuple(mins),
          "max", tuple(maxs),
          "tamanho", tuple(maxs - mins),
          "triangulos", tris)


def main():
    limpar()
    estrutura()
    tampo()
    painel()
    gav, pivo_gav = gaveta()
    aparentar(gav, vazio("Gaveta", pivo_gav))
    morsa()
    man, pivo_man = manivela()
    aparentar(man, vazio("MorsaManivela", pivo_man))
    bol, pivo_bol = bolsa()
    aparentar(bol, vazio("Bolsa", pivo_bol))
    corda()
    colisao()
    metricas()
    glb = os.path.join(SAIDA, "mesa.glb")
    bpy.ops.export_scene.gltf(
        filepath=glb, export_format="GLB",
        export_apply=True, export_yup=True)
    blend = os.path.join(SAIDA, "mesa.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    print("GLB", glb, os.path.getsize(glb))
    print("BLEND", blend, os.path.getsize(blend))


if __name__ == "__main__":
    main()
