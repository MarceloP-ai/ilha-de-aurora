"""Urso da caverna -- modelagem no Blender (laboratorio).

Criatura da folha do Marcelo (390343_12_igvk.png,
2026-12-14): urso voxel-organico para a caverna,
modelado fora do Godot e importado em GLB (mesmo
metodo da caverna). A folha manda nas medidas e nos
destinos de textura:

  quadrupede 1,75 m de altura, 2,40 m de comprimento;
  bipede 2,85 m; ombros 1,55 m; Nino ~2,59 m.
  Cabeca/torso/patas: pelagem marrom (dorso/corocova
  em pelagem escura derivada). Focinho e interior
  (barriga): bege/marrom claro. Garras, nariz e
  olhos: escuro (pedra/cinza). Detalhe de musgo da
  folha: manchas discretas no dorso.

Partes individuais com pivo proprio, para pose e
animacao futura sem esqueleto nesta etapa:
  Torso (raiz, pivo no quadril) > Cabeca > Focinho,
  Torso > Pernas dianteiras/traseiras e Cauda.
Sem IA, combate ou comportamento: so o modelo e as
poses de previa do laboratorio (quadrupede/bipede/
idle/andar). Producao intacta.

Os destinos de textura viajam na UV2 (TEXCOORD_1 do
glTF): x = regiao do atlas, y = modo (escala do
triplanar no shader do laboratorio). Atencao: o
exportador glTF inverte o V, por isso no GLB fica
y = 1 - modo e o shader decodifica (modo = 1 - UV2.y)
-- auditoria de texturas da caverna, 2026-12-14.
O GLB tambem leva as texturas embutidas nos
materiais, para abrir certo em qualquer visualizador.

Uso (bpy headless):
  python tools/modelar_urso_blender.py <raiz_projeto>
Saida: laboratorio_visual/ilha/urso_glb/
  urso.glb (+ .blend editavel)
Convencao: frente do urso para -Y no Blender, que o
exportador glTF converte para +Z no Godot. Metros.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Vector, noise

RAIZ = os.path.abspath(sys.argv[-1])
SAIDA = os.path.join(
    RAIZ, "laboratorio_visual", "ilha", "urso_glb")
TEX = os.path.join(RAIZ, "materiais", "texturas")
os.makedirs(SAIDA, exist_ok=True)

# Destinos da folha: material -> (regiao do atlas, modo).
# Atlas urso_atlas.png 3x2: 0 pelagem, 1 bege,
# 2 garras/nariz/olhos, 3 musgo, 4 pelagem escura,
# 5 bege claro. Modo = escala do triplanar no shader.
DESTINOS = {
    "PelagemMarrom": (0.0, 0.0),
    "BegeFocinho": (1.0, 1.0),
    "EscuroGarras": (2.0, 2.0),
    "MusgoDetalhe": (3.0, 3.0),
    "PelagemEscura": (4.0, 0.0),
    "BegeClaro": (5.0, 1.0),
}
TEXTURAS = {
    "PelagemMarrom": "urso_pelagem.png",
    "BegeFocinho": "urso_bege.png",
    "EscuroGarras": "urso_garras.png",
    "MusgoDetalhe": "urso_musgo.png",
    "PelagemEscura": "urso_pelagem_escura.png",
    "BegeClaro": "urso_bege_claro.png",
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
    bsdf.inputs["Roughness"].default_value = 0.95
    caminho = os.path.join(TEX, TEXTURAS[nome])
    img = bpy.data.images.load(caminho)
    no = mat.node_tree.nodes.new("ShaderNodeTexImage")
    no.image = img
    uvno = mat.node_tree.nodes.new("ShaderNodeUVMap")
    uvno.uv_map = "UVMap"
    mat.node_tree.links.new(
        uvno.outputs["UV"], no.inputs["Vector"])
    mat.node_tree.links.new(
        no.outputs["Color"], bsdf.inputs["Base Color"])
    MATERIAIS[nome] = mat
    return mat


def aplicar(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(
        location=True, rotation=True, scale=True)
    obj.select_set(False)


def caixa(tamanho, pos, mat_nome, bevel=0.08, rot=None):
    bpy.ops.mesh.primitive_cube_add(location=pos)
    obj = bpy.context.active_object
    obj.dimensions = tamanho
    if rot:
        obj.rotation_euler = rot
    aplicar(obj)
    if bevel > 0:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
    obj.data.materials.append(material(mat_nome))
    return obj


def esfera(raio, pos, mat_nome, escala=(1, 1, 1)):
    bpy.ops.mesh.primitive_ico_sphere_add(
        subdivisions=2, radius=raio, location=pos)
    obj = bpy.context.active_object
    obj.scale = escala
    aplicar(obj)
    obj.data.materials.append(material(mat_nome))
    return obj


def garra(pos):
    # Cone curto a apontar para a frente (-Y) e para
    # baixo, como as garras da folha.
    bpy.ops.mesh.primitive_cone_add(
        radius1=0.035, radius2=0.004, depth=0.17,
        location=pos,
        rotation=(math.radians(-102), 0, 0))
    obj = bpy.context.active_object
    aplicar(obj)
    obj.data.materials.append(material("EscuroGarras"))
    return obj


def parte(nome, pecas, pivo, ruido_amp=0.010):
    """Junta as pecas numa parte com origem no pivo."""
    bpy.ops.object.select_all(action="DESELECT")
    for p in pecas:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = nome
    # Contorno organico leve: ruido radial pequeno,
    # sem desfazer o leitura voxel das caixas.
    if ruido_amp > 0:
        pontos = [v.co for v in obj.data.vertices]
        centro = Vector((
            sum(p.x for p in pontos) / len(pontos),
            sum(p.y for p in pontos) / len(pontos),
            sum(p.z for p in pontos) / len(pontos)))
        for v in obj.data.vertices:
            d = v.co - centro
            if d.length > 0.001:
                n = noise.noise(
                    v.co * 2.6 + Vector((3.7, 1.3, 5.1)))
                v.co += d.normalized() * n * ruido_amp
            if v.co.z < 0.0:
                v.co.z = 0.0
        obj.data.update()
    for p in obj.data.polygons:
        p.use_smooth = True
    # Origem no pivo da parte (posicao do objeto =
    # pivo, geometria relativa a ele).
    obj.data.transform(
        Matrix.Translation(Vector(pivo) * -1.0))
    obj.location = pivo
    obj.data.update()
    return obj


def uv_inteligente(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15,
                             island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


def destino(obj):
    """UV2 com o destino de textura da folha, por slot
    de material (ver DESTINOS no cabecalho)."""
    malha = obj.data
    if len(malha.uv_layers) == 1:
        malha.uv_layers.new(name="UV2")
    uv2 = malha.uv_layers[1]
    por_slot = {}
    for i, slot in enumerate(malha.materials):
        if slot and slot.name in DESTINOS:
            por_slot[i] = DESTINOS[slot.name]
    for pol in malha.polygons:
        reg, mod = por_slot.get(pol.material_index,
                                (0.0, 0.0))
        for li in pol.loop_indices:
            uv2.data[li].uv = (reg, mod)


def torso():
    pecas = [
        caixa((1.18, 1.52, 1.00), (0, 0.08, 1.14),
              "PelagemMarrom", bevel=0.16),
        # Corocova dos ombros: topo a 1,75 m (folha).
        caixa((0.98, 0.84, 0.58), (0, -0.34, 1.46),
              "PelagemEscura", bevel=0.16),
        caixa((1.02, 0.58, 0.88), (0, -0.52, 1.00),
              "PelagemMarrom", bevel=0.15),
        caixa((1.08, 0.66, 0.96), (0, 0.60, 1.20),
              "PelagemMarrom", bevel=0.17),
        # Barriga bege (interior da folha): le-se na
        # postura bipede, discreta em quadrupede.
        caixa((0.62, 0.95, 0.36), (0, -0.16, 0.76),
              "BegeFocinho", bevel=0.16),
        # Detalhe de musgo da folha, discreto no dorso.
        esfera(0.16, (0.28, -0.30, 1.68),
               "MusgoDetalhe", escala=(1.2, 1.4, 0.35)),
        esfera(0.13, (-0.34, 0.18, 1.62),
               "MusgoDetalhe", escala=(1.1, 1.3, 0.35)),
        esfera(0.11, (0.18, 0.55, 1.64),
               "MusgoDetalhe", escala=(1.0, 1.2, 0.35)),
    ]
    return parte("Torso", pecas, (0, 0.45, 0.98))


def cabeca():
    pecas = [
        caixa((0.84, 0.66, 0.74), (0, -0.82, 1.32),
              "PelagemMarrom", bevel=0.16),
        caixa((0.62, 0.26, 0.26), (0, -1.02, 1.56),
              "PelagemMarrom", bevel=0.09),
    ]
    for lado in (-1, 1):
        pecas.append(caixa(
            (0.38, 0.38, 0.46),
            (lado * 0.33, -0.98, 1.18),
            "PelagemMarrom", bevel=0.13))
        pecas.append(caixa(
            (0.30, 0.20, 0.28),
            (lado * 0.30, -0.68, 1.60),
            "PelagemMarrom", bevel=0.09))
        pecas.append(caixa(
            (0.16, 0.06, 0.16),
            (lado * 0.30, -0.77, 1.60),
            "BegeFocinho", bevel=0.03))
        pecas.append(caixa(
            (0.11, 0.07, 0.13),
            (lado * 0.22, -1.16, 1.46),
            "EscuroGarras", bevel=0.02))
        pecas.append(caixa(
            (0.03, 0.02, 0.035),
            (lado * 0.20, -1.20, 1.50),
            "BegeClaro", bevel=0.005))
        pecas.append(caixa(
            (0.20, 0.06, 0.07),
            (lado * 0.23, -1.12, 1.60),
            "PelagemEscura", bevel=0.02,
            rot=(0, 0, -lado * 0.25)))
    return parte("Cabeca", pecas, (0, -0.58, 1.32),
                 ruido_amp=0.007)


def focinho():
    pecas = [
        caixa((0.46, 0.38, 0.38), (0, -1.12, 1.18),
              "BegeFocinho", bevel=0.11),
        caixa((0.36, 0.30, 0.14), (0, -1.16, 1.34),
              "BegeClaro", bevel=0.06),
        caixa((0.22, 0.10, 0.15), (0, -1.26, 1.30),
              "EscuroGarras", bevel=0.04),
        caixa((0.18, 0.04, 0.05), (0, -1.295, 1.08),
              "EscuroGarras", bevel=0.015),
        caixa((0.30, 0.26, 0.16), (0, -1.18, 1.02),
              "BegeFocinho", bevel=0.06),
    ]
    return parte("Focinho", pecas, (0, -1.12, 1.22),
                 ruido_amp=0.004)


def perna_dianteira(lado):
    x = lado * 0.46
    pecas = [
        caixa((0.38, 0.44, 0.74), (x, -0.46, 0.66),
              "PelagemMarrom", bevel=0.12),
        caixa((0.34, 0.38, 0.56), (x, -0.48, 0.26),
              "PelagemMarrom", bevel=0.10),
        caixa((0.36, 0.54, 0.18), (x, -0.56, 0.09),
              "PelagemMarrom", bevel=0.07),
    ]
    for dx in (-0.12, -0.04, 0.04, 0.12):
        pecas.append(garra((x + dx, -0.86, 0.07)))
    nome = "PernaDianteira" + ("Esq" if lado < 0
                               else "Dir")
    return parte(nome, pecas, (x, -0.46, 0.96))


def perna_traseira(lado):
    x = lado * 0.46
    pecas = [
        caixa((0.46, 0.64, 0.80), (lado * 0.48, 0.50, 0.70),
              "PelagemMarrom", bevel=0.15,
              rot=(0.12, 0, 0)),
        caixa((0.36, 0.40, 0.58), (x, 0.60, 0.28),
              "PelagemMarrom", bevel=0.10),
        caixa((0.38, 0.64, 0.18), (x, 0.44, 0.09),
              "PelagemMarrom", bevel=0.07),
    ]
    for dx in (-0.11, 0.0, 0.11):
        pecas.append(garra((x + dx, 0.09, 0.07)))
    nome = "PernaTraseira" + ("Esq" if lado < 0
                              else "Dir")
    return parte(nome, pecas, (x, 0.52, 0.98))


def cauda():
    pecas = [
        caixa((0.32, 0.30, 0.34), (0, 0.96, 1.30),
              "PelagemMarrom", bevel=0.12,
              rot=(-0.45, 0, 0)),
    ]
    return parte("Cauda", pecas, (0, 0.84, 1.36))


def metricas(obj):
    tris = sum(len(p.vertices) - 2
               for p in obj.data.polygons)
    pontos = [obj.matrix_world @ v.co
              for v in obj.data.vertices]
    dims = [max(c[i] for c in pontos)
            - min(c[i] for c in pontos) for i in range(3)]
    return {"triangulos": tris,
            "vertices": len(obj.data.vertices),
            "dimensoes": [round(d, 3) for d in dims],
            "pivo": [round(c, 3) for c in obj.location]}


def main():
    limpar()
    partes = {
        "Torso": torso(),
        "Cabeca": cabeca(),
        "Focinho": focinho(),
        "PernaDianteiraEsq": perna_dianteira(-1),
        "PernaDianteiraDir": perna_dianteira(1),
        "PernaTraseiraEsq": perna_traseira(-1),
        "PernaTraseiraDir": perna_traseira(1),
        "Cauda": cauda(),
    }
    for obj in partes.values():
        uv_inteligente(obj)
        destino(obj)
    # Hierarquia de pivos: Torso raiz (quadril),
    # Cabeca e pernas e cauda filhos do Torso,
    # Focinho filho da Cabeca. Poses do laboratorio
    # rodam estes nos; sem esqueleto nesta etapa.
    bpy.context.view_layer.update()
    pais = {"Cabeca": "Torso", "Focinho": "Cabeca",
            "PernaDianteiraEsq": "Torso",
            "PernaDianteiraDir": "Torso",
            "PernaTraseiraEsq": "Torso",
            "PernaTraseiraDir": "Torso",
            "Cauda": "Torso"}
    for filho_nome, pai_nome in pais.items():
        filho = partes[filho_nome]
        pai = partes[pai_nome]
        filho.parent = pai
        filho.matrix_parent_inverse = \
            pai.matrix_world.inverted()
    bpy.context.view_layer.update()

    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o.data.uv_layers:
            o.data.uv_layers.active = o.data.uv_layers[0]
    bpy.ops.object.select_all(action="SELECT")
    glb = os.path.join(SAIDA, "urso.glb")
    bpy.ops.export_scene.gltf(
        filepath=glb, export_format="GLB",
        export_apply=True, export_yup=True,
        export_vertex_color="NONE")
    blend = os.path.join(SAIDA, "urso.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)

    relatorio = {o.name: metricas(o)
                 for o in bpy.context.scene.objects
                 if o.type == "MESH"}
    todos = [o.matrix_world @ v.co
             for o in bpy.context.scene.objects
             if o.type == "MESH" for v in o.data.vertices]
    relatorio["_total"] = {
        "triangulos": sum(
            v["triangulos"] for k, v in relatorio.items()
            if not k.startswith("_")),
        "dimensoes": [
            round(max(c[i] for c in todos)
                  - min(c[i] for c in todos), 3)
            for i in range(3)],
        "min": [round(min(c[i] for c in todos), 3)
                for i in range(3)],
        "max": [round(max(c[i] for c in todos), 3)
                for i in range(3)],
    }
    relatorio["_arquivos"] = {
        "glb_bytes": os.path.getsize(glb),
        "blend_bytes": os.path.getsize(blend)}
    print("METRICAS_URSO_GLB " + json.dumps(relatorio))


main()
