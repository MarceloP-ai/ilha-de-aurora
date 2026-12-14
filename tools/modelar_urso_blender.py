"""Urso da caverna -- modelagem no Blender (laboratorio).

Criatura da folha do Marcelo (390343_12_igvk.png,
2026-12-14): urso voxel-organico para a caverna,
modelado fora do Godot e importado em GLB (mesmo
metodo da caverna). A folha manda nas medidas e nos
destinos de textura:

  quadrupede 1,75 m de altura, 2,40 m de comprimento;
  bipede 2,85 m; ombros 1,55 m; Nino ~2,59 m.
  Cabeca/torso/patas: pelagem marrom. Focinho e
  interior (barriga): bege/marrom claro. Garras,
  nariz e olhos: escuro (pedra/cinza). A amostra de
  musgo/floresta da folha e detalhe de ambiente, nao
  manchas verdes sobre o urso.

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
        # Bevel igual a metade da menor dimensao
        # colapsa faces (48 triangulos degenerados nas
        # orelhas internas da primeira versao).
        mod.width = min(bevel, min(tamanho) * 0.42)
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
    # baixo, como as garras da folha. O eixo +Z do
    # cone (ponta) roda +102 graus em X para -Y; com
    # -102 a ponta ficava enterrada na pata e a base
    # larga lia como peca solta a frente dela.
    bpy.ops.mesh.primitive_cone_add(
        vertices=12, radius1=0.032, radius2=0.004,
        depth=0.15, end_fill_type="TRIFAN",
        location=pos,
        rotation=(math.radians(102), 0, 0))
    obj = bpy.context.active_object
    aplicar(obj)
    obj.data.materials.append(material("EscuroGarras"))
    return obj


def _caixa_mundo(obj):
    pontos = [obj.matrix_world @ Vector(c)
              for c in obj.bound_box]
    return ([min(p[i] for p in pontos) for i in range(3)],
            [max(p[i] for p in pontos) for i in range(3)])


def _sobrepoe(a, b):
    amin, amax = _caixa_mundo(a)
    bmin, bmax = _caixa_mundo(b)
    return all(min(amax[i], bmax[i])
               - max(amin[i], bmin[i]) > 0.015
               for i in range(3))


def _unir_mesmo_material(pecas):
    """Boolean union das pecas sobrepostas do mesmo
    material. Juntar (join) apenas empilhava volumes
    fechados a intersectar-se, com faces internas e
    costuras visiveis nas pernas/torso/cabeca."""
    grupos = {}
    for p in pecas:
        nome = p.data.materials[0].name
        grupos.setdefault(nome, []).append(p)
    resultado = []
    for grupo in grupos.values():
        base = grupo[0]
        restantes = grupo[1:]
        progresso = True
        while restantes and progresso:
            progresso = False
            for outra in list(restantes):
                if not _sobrepoe(base, outra):
                    continue
                mod = base.modifiers.new("Uniao", "BOOLEAN")
                mod.operation = "UNION"
                mod.solver = "EXACT"
                mod.object = outra
                bpy.context.view_layer.objects.active = base
                bpy.ops.object.modifier_apply(
                    modifier=mod.name)
                bpy.data.objects.remove(outra, do_unlink=True)
                restantes.remove(outra)
                progresso = True
        resultado.append(base)
        resultado.extend(restantes)
    return resultado


def parte(nome, pecas, pivo, ruido_amp=0.006):
    """Une os volumes e junta numa parte com pivo."""
    pecas = _unir_mesmo_material(pecas)
    bpy.ops.object.select_all(action="DESELECT")
    for p in pecas:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = nome
    # Contorno organico leve e simetrico: amostrar o
    # ruido em |x| evita cabeca/patas tortas entre os
    # lados. A sola fica plana sem achatar vertices
    # acima dela.
    if ruido_amp > 0:
        pontos = [v.co for v in obj.data.vertices]
        centro = Vector((
            sum(p.x for p in pontos) / len(pontos),
            sum(p.y for p in pontos) / len(pontos),
            sum(p.z for p in pontos) / len(pontos)))
        # Detalhes pequenos (olhos, nariz, garras,
        # interior das orelhas) nao recebem ruido: ele
        # deslocava pontas de garra e criava triangulos
        # minusculos/degenerados.
        com_ruido = set()
        for pol in obj.data.polygons:
            slot = obj.data.materials[pol.material_index]
            if slot and slot.name == "PelagemMarrom":
                com_ruido.update(pol.vertices)
        for v in obj.data.vertices:
            if v.index not in com_ruido:
                continue
            original_z = v.co.z
            d = v.co - centro
            if d.length > 0.001:
                amostra = Vector((abs(v.co.x), v.co.y,
                                  v.co.z))
                n = noise.noise(
                    amostra * 2.6 + Vector((3.7, 1.3, 5.1)))
                v.co += d.normalized() * n * ruido_amp
            if original_z < 0.02:
                v.co.z = 0.0
        obj.data.update()
    # Limpeza topologica apos uniao/ruido: soldar
    # duplicados quase coincidentes, apagar faces
    # degeneradas e orientar normais para fora.
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0001)
    bpy.ops.mesh.dissolve_degenerate(threshold=0.0001)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)
    # Faces planas voxel legiveis e bevel suave; smooth
    # em tudo inflava as caixas e criava sombras falsas.
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    try:
        bpy.ops.object.shade_auto_smooth(angle=0.65)
    except Exception:
        for p in obj.data.polygons:
            p.use_smooth = True
    obj.select_set(False)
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
        # Pescoco inclinado: sem ele a cabeca lia
        # fundida num bloco unico com o torso.
        caixa((0.78, 0.56, 0.72), (0, -0.70, 1.16),
              "PelagemMarrom", bevel=0.15,
              rot=(-0.22, 0, 0)),
        caixa((1.12, 0.80, 0.92), (0, -0.38, 1.08),
              "PelagemMarrom", bevel=0.16),
        caixa((1.08, 0.94, 0.96), (0, 0.18, 1.12),
              "PelagemMarrom", bevel=0.17),
        caixa((1.04, 0.64, 0.92), (0, 0.62, 1.14),
              "PelagemMarrom", bevel=0.17),
        # Corcova arredondada na mesma pelagem, topo a
        # 1,75 m; a caixa escura anterior lia como uma
        # placa pousada sobre o dorso.
        esfera(0.36, (0, -0.34, 1.50),
               "PelagemMarrom", escala=(1.35, 1.55, 0.70)),
        # Barriga bege oval embutida no peito: le-se na
        # postura bipede sem virar caixa sob o torso.
        esfera(0.34, (0, -0.18, 0.72),
               "BegeFocinho", escala=(0.95, 1.35, 0.35)),
    ]
    return parte("Torso", pecas, (0, 0.42, 0.98))

def cabeca():
    pecas = [
        caixa((0.82, 0.64, 0.68), (0, -0.86, 1.24),
              "PelagemMarrom", bevel=0.16),
        caixa((0.68, 0.34, 0.34), (0, -1.00, 1.42),
              "PelagemMarrom", bevel=0.10),
    ]
    for lado in (-1, 1):
        pecas.append(caixa(
            (0.36, 0.40, 0.44),
            (lado * 0.32, -0.98, 1.12),
            "PelagemMarrom", bevel=0.13))
        # Orelhas acima da cabeca e com a face interna
        # virada para a frente; antes ficavam embutidas
        # atras da testa, so 5 cm acima dela.
        pecas.append(caixa(
            (0.30, 0.18, 0.34),
            (lado * 0.31, -0.70, 1.58),
            "PelagemMarrom", bevel=0.08))
        pecas.append(caixa(
            (0.16, 0.035, 0.18),
            (lado * 0.31, -0.805, 1.58),
            "BegeFocinho", bevel=0.015))
        # Olhos quase rente a face, nao cubos salientes.
        pecas.append(caixa(
            (0.09, 0.035, 0.11),
            (lado * 0.22, -1.165, 1.36),
            "EscuroGarras", bevel=0.015))
    return parte("Cabeca", pecas, (0, -0.60, 1.24),
                 ruido_amp=0.006)

def focinho():
    pecas = [
        caixa((0.48, 0.42, 0.40), (0, -1.14, 1.10),
              "BegeFocinho", bevel=0.11),
        caixa((0.36, 0.34, 0.18), (0, -1.18, 1.25),
              "BegeClaro", bevel=0.06),
        caixa((0.34, 0.34, 0.18), (0, -1.16, 0.94),
              "BegeFocinho", bevel=0.06),
        # Nariz saliente e boca recuada sob ele; antes
        # os dois eram fendas planas na mesma face.
        caixa((0.24, 0.12, 0.16), (0, -1.36, 1.20),
              "EscuroGarras", bevel=0.04),
        caixa((0.16, 0.035, 0.045), (0, -1.345, 1.02),
              "EscuroGarras", bevel=0.015),
    ]
    return parte("Focinho", pecas, (0, -1.10, 1.12),
                 ruido_amp=0.002)

def perna_dianteira(lado):
    x = lado * 0.44
    pecas = [
        caixa((0.36, 0.42, 0.68), (x, -0.44, 0.68),
              "PelagemMarrom", bevel=0.12),
        caixa((0.32, 0.36, 0.52), (x, -0.46, 0.27),
              "PelagemMarrom", bevel=0.10),
        caixa((0.34, 0.48, 0.17), (x, -0.54, 0.085),
              "PelagemMarrom", bevel=0.07),
    ]
    for dx in (-0.12, -0.04, 0.04, 0.12):
        pecas.append(garra((x + dx, -0.82, 0.065)))
    nome = "PernaDianteira" + ("Esq" if lado < 0
                               else "Dir")
    return parte(nome, pecas, (x, -0.44, 0.98))

def perna_traseira(lado):
    x = lado * 0.45
    pecas = [
        caixa((0.44, 0.62, 0.78), (lado * 0.47, 0.50, 0.72),
              "PelagemMarrom", bevel=0.15,
              rot=(0.10, 0, 0)),
        caixa((0.34, 0.38, 0.54), (x, 0.58, 0.28),
              "PelagemMarrom", bevel=0.10),
        caixa((0.36, 0.58, 0.17), (x, 0.42, 0.085),
              "PelagemMarrom", bevel=0.07),
    ]
    # Quatro garras tambem atras, como nas dianteiras.
    for dx in (-0.12, -0.04, 0.04, 0.12):
        pecas.append(garra((x + dx, 0.09, 0.065)))
    nome = "PernaTraseira" + ("Esq" if lado < 0
                              else "Dir")
    return parte(nome, pecas, (x, 0.50, 0.98))

def cauda():
    pecas = [
        caixa((0.30, 0.26, 0.32), (0, 0.84, 1.28),
              "PelagemMarrom", bevel=0.11,
              rot=(-0.35, 0, 0)),
    ]
    return parte("Cauda", pecas, (0, 0.74, 1.30))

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
