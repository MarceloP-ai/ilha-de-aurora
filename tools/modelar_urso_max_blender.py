"""Urso MAXIMO -- teste de capacidade de modelagem
(laboratorio, 2026-12-14). Mesmo urso da folha do
Marcelo (390343_12_igvk.png), melhor abordagem que
consigo executar por script no Blender:

  forma organica tipo escultura (metaballs fundidas
  numa casca unica) -> remesh voxel -> decimacao
  limpa (retopologia aproximada) -> UV inteligente +
  destino de textura na UV2 -> cor de vertice
  (dorso escuro/barriga clara) -> esqueleto com
  ossos (coluna/pescoco/mandibula/orelhas/pernas
  com joelho e pata/cauda) e pesos por distancia ->
  animacoes idle/andar/bipede/rugido/dormir no GLB
  -> LOD1/LOD2 decimados -> proxies de colisao.

Medidas da folha: quadrupede 1,75 x 2,40 m, bipede
2,85 m, ombros 1,55 m. Frente para -Y no Blender
(+Z no Godot). Saida:
laboratorio_visual/ilha/urso_max_glb/urso_max.glb
(+ .blend). Producao intacta.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

RAIZ = os.path.abspath(sys.argv[-1])
SAIDA = os.path.join(RAIZ, "laboratorio_visual",
                     "ilha", "urso_max_glb")
TEX = os.path.join(RAIZ, "materiais", "texturas")
os.makedirs(SAIDA, exist_ok=True)

DESTINOS = {
    "PelagemMarrom": (0.0, 0.0),
    "BegeFocinho": (1.0, 1.0),
    "EscuroGarras": (2.0, 2.0),
    "BegeClaro": (5.0, 1.0),
}
TEXTURAS = {
    "PelagemMarrom": "urso_pelagem.png",
    "BegeFocinho": "urso_bege.png",
    "EscuroGarras": "urso_garras.png",
    "BegeClaro": "urso_bege_claro.png",
}
MATERIAIS = {}


def limpar():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for bloco in (bpy.data.meshes, bpy.data.materials,
                  bpy.data.cameras, bpy.data.lights,
                  bpy.data.armatures, bpy.data.actions):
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
    img = bpy.data.images.load(
        os.path.join(TEX, TEXTURAS[nome]))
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


def metabola(nome, elementos, mat_nome, resolucao=0.028):
    """elementos: (centro, raio, escala_xyz). Casca
    organica unica tipo escultura."""
    bpy.ops.object.metaball_add(
        type="BALL", location=elementos[0][0])
    obj = bpy.context.active_object
    obj.name = nome
    mb = obj.data
    mb.resolution = resolucao
    mb.render_resolution = resolucao
    mb.threshold = 0.55
    primeiro = mb.elements[0]
    todos = [primeiro]
    for _ in elementos[1:]:
        todos.append(mb.elements.new())
    for el, (centro, raio, escala) in zip(todos,
                                           elementos):
        el.co = Vector(centro) - Vector(elementos[0][0])
        el.radius = raio
        el.type = "ELLIPSOID"
        el.size_x, el.size_y, el.size_z = escala
        el.stiffness = 2.0
    bpy.context.view_layer.update()
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    obj.name = nome
    aplicar(obj)
    obj.data.materials.append(material(mat_nome))
    return obj


def remesh_decimar(obj, voxel, tris_alvo):
    mod = obj.modifiers.new("Remesh", "REMESH")
    mod.mode = "VOXEL"
    mod.voxel_size = voxel
    mod.use_smooth_shade = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    tris = sum(len(p.vertices) - 2
               for p in obj.data.polygons)
    if tris > tris_alvo:
        dec = obj.modifiers.new("Decimar", "DECIMATE")
        dec.decimate_type = "COLLAPSE"
        dec.ratio = max(0.02, tris_alvo / tris)
        dec.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=dec.name)
    # Limpeza: soldar, degenerados, normais.
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.mesh.dissolve_degenerate(threshold=0.0005)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)
    for p in obj.data.polygons:
        p.use_smooth = True
    return obj


def esfera(nome, raio, pos, mat_nome, escala=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=16, ring_count=12, radius=raio,
        location=pos)
    obj = bpy.context.active_object
    obj.name = nome
    obj.scale = escala
    aplicar(obj)
    for p in obj.data.polygons:
        p.use_smooth = True
    obj.data.materials.append(material(mat_nome))
    return obj


def cone_garra(pos):
    bpy.ops.mesh.primitive_cone_add(
        vertices=10, radius1=0.030, radius2=0.003,
        depth=0.16, end_fill_type="TRIFAN",
        location=pos,
        rotation=(math.radians(100), 0, 0))
    obj = bpy.context.active_object
    aplicar(obj)
    obj.data.materials.append(material("EscuroGarras"))
    return obj


def juntar(nome, pecas):
    bpy.ops.object.select_all(action="DESELECT")
    for p in pecas:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.join()
    obj = bpy.context.active_object
    obj.name = nome
    return obj


def uv_e_destino(obj, mat_nome):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15,
                             island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)
    malha = obj.data
    if len(malha.uv_layers) == 1:
        malha.uv_layers.new(name="UV2")
    uv2 = malha.uv_layers[1]
    reg, mod = DESTINOS[mat_nome]
    for pol in malha.polygons:
        for li in pol.loop_indices:
            uv2.data[li].uv = (reg, mod)


def cor_vertice_corpo(obj):
    """Dorso mais escuro, flancos quentes, parte
    inferior clara: pintura por vertice sobre a
    textura da amostra."""
    malha = obj.data
    camada = malha.color_attributes.new(
        name="Color", type="FLOAT_COLOR",
        domain="POINT")
    for i, v in enumerate(malha.vertices):
        z = v.co.z
        dorso = max(0.0, min(1.0, (z - 1.15) / 0.55))
        baixo = max(0.0, min(1.0, (0.75 - z) / 0.6))
        r = 1.0 - dorso * 0.28 + baixo * 0.10
        g = 1.0 - dorso * 0.32 + baixo * 0.06
        b = 1.0 - dorso * 0.30
        camada.data[i].color = (r, g, b, 1.0)
    malha.color_attributes.active_color = camada


# --- Corpo: casca organica unica -----------------
def corpo():
    el = []
    # Torso: quadril, barriga, peito, corcova.
    el += [
        ((0, 0.52, 1.10), 0.52, (1.05, 1.0, 1.0)),
        ((0, 0.18, 1.06), 0.55, (1.05, 1.05, 1.02)),
        ((0, -0.20, 1.10), 0.54, (1.06, 1.0, 1.05)),
        ((0, -0.48, 1.16), 0.50, (1.05, 0.95, 1.05)),
        ((0, -0.34, 1.46), 0.40, (1.15, 1.25, 0.85)),
        ((0, 0.55, 1.30), 0.42, (1.05, 0.9, 0.9)),
        # Pescoco e cabeca com bochechas e testa.
        ((0, -0.72, 1.24), 0.40, (1.0, 0.95, 1.0)),
        ((0, -0.92, 1.30), 0.38, (1.08, 0.95, 1.0)),
        ((0, -0.98, 1.44), 0.30, (1.05, 0.85, 0.8)),
        # Cauda curta.
        ((0, 0.88, 1.30), 0.20, (0.9, 1.0, 0.95)),
    ]
    for lado in (-1, 1):
        el += [
            # Bochecha e orelha.
            ((lado * 0.30, -1.00, 1.18), 0.26,
             (0.95, 0.95, 0.95)),
            ((lado * 0.28, -0.80, 1.59), 0.19,
             (1.0, 0.62, 1.05)),
            # Perna dianteira: ombro, antebraco, pata.
            ((lado * 0.44, -0.46, 0.82), 0.30,
             (0.95, 1.0, 1.35)),
            ((lado * 0.45, -0.48, 0.42), 0.25,
             (0.92, 0.95, 1.30)),
            ((lado * 0.45, -0.52, 0.20), 0.22,
             (0.92, 1.0, 1.0)),
            ((lado * 0.45, -0.58, 0.08), 0.21,
             (0.95, 1.35, 0.66)),
            # Perna traseira: coxa grossa, canela, pata.
            ((lado * 0.47, 0.52, 0.84), 0.36,
             (0.95, 1.05, 1.30)),
            ((lado * 0.46, 0.58, 0.42), 0.26,
             (0.92, 0.95, 1.25)),
            ((lado * 0.46, 0.52, 0.20), 0.22,
             (0.92, 1.0, 1.0)),
            ((lado * 0.46, 0.40, 0.08), 0.22,
             (0.95, 1.45, 0.66)),
        ]
    obj = metabola("Corpo", el, "PelagemMarrom")
    # Solas planas no chao.
    for v in obj.data.vertices:
        if v.co.z < 0.015:
            v.co.z = 0.0
    obj.data.update()
    remesh_decimar(obj, 0.021, 8200)
    for v in obj.data.vertices:
        if v.co.z < 0.012:
            v.co.z = 0.0
    obj.data.update()
    cor_vertice_corpo(obj)
    return obj


def focinho():
    el = [
        ((0, -1.24, 1.12), 0.26, (0.95, 1.05, 0.92)),
        ((0, -1.30, 1.16), 0.20, (0.92, 1.0, 0.88)),
        ((0, -1.28, 1.28), 0.18, (0.95, 1.0, 0.75)),
    ]
    obj = metabola("Focinho", el, "BegeFocinho",
                   resolucao=0.02)
    remesh_decimar(obj, 0.02, 900)
    return obj


def mandibula():
    el = [
        ((0, -1.14, 0.98), 0.20, (0.9, 1.1, 0.72)),
        ((0, -1.28, 1.00), 0.15, (0.88, 1.0, 0.7)),
    ]
    obj = metabola("Mandibula", el, "BegeFocinho",
                   resolucao=0.02)
    remesh_decimar(obj, 0.02, 520)
    return obj


def detalhes():
    pecas = {}
    # Barriga/peito bege oval embutido.
    pecas["Barriga"] = esfera(
        "Barriga", 0.36, (0, -0.22, 0.78),
        "BegeFocinho", escala=(0.92, 1.45, 0.42))
    # Nariz e olhos escuros com brilho (esferas).
    pecas["Nariz"] = esfera(
        "Nariz", 0.11, (0, -1.36, 1.22),
        "EscuroGarras", escala=(1.25, 0.75, 0.85))
    olhos = []
    for lado in (-1, 1):
        olhos.append(esfera(
            "Olho", 0.052, (lado * 0.23, -1.24, 1.40),
            "EscuroGarras", escala=(1.0, 0.72, 1.15)))
        olhos.append(esfera(
            "BrilhoOlho", 0.016,
            (lado * 0.21, -1.285, 1.44),
            "BegeClaro"))
        # Interior da orelha bege.
        olhos.append(esfera(
            "OrelhaInterna", 0.085,
            (lado * 0.28, -0.88, 1.60),
            "BegeFocinho", escala=(1.0, 0.28, 0.82)))
    pecas["Olhos"] = juntar("Olhos", olhos)
    # Garras: 4 por pata, cones curvos para a frente.
    garras = []
    for lado in (-1, 1):
        for dx in (-0.12, -0.04, 0.04, 0.12):
            garras.append(cone_garra(
                (lado * 0.45 + dx, -0.84, 0.07)))
            garras.append(cone_garra(
                (lado * 0.46 + dx, 0.10, 0.07)))
    pecas["Garras"] = juntar("Garras", garras)
    return pecas


# --- Esqueleto -----------------------------------
OSSOS = [
    # nome, pai, cabeca, cauda, raio de influencia
    ("Quadril", None, (0, 0.45, 1.04), (0, 0.15, 1.12),
     0.58),
    ("Coluna", "Quadril", (0, 0.15, 1.12),
     (0, -0.22, 1.18), 0.56),
    ("Peito", "Coluna", (0, -0.22, 1.18),
     (0, -0.55, 1.22), 0.54),
    ("Pescoco", "Peito", (0, -0.55, 1.22),
     (0, -0.80, 1.30), 0.46),
    ("Cabeca", "Pescoco", (0, -0.80, 1.30),
     (0, -1.08, 1.34), 0.46),
    ("MandibulaOsso", "Cabeca", (0, -0.96, 1.10),
     (0, -1.34, 1.02), 0.26),
    ("OrelhaEsq", "Cabeca", (-0.30, -0.76, 1.56),
     (-0.34, -0.74, 1.78), 0.20),
    ("OrelhaDir", "Cabeca", (0.30, -0.76, 1.56),
     (0.34, -0.74, 1.78), 0.20),
    ("Cauda1", "Quadril", (0, 0.78, 1.28),
     (0, 0.96, 1.36), 0.26),
    ("Cauda2", "Cauda1", (0, 0.96, 1.36),
     (0, 1.06, 1.30), 0.20),
]
for lado, sufixo in ((-1, "Esq"), (1, "Dir")):
    x = lado * 0.45
    OSSOS += [
        ("Ombro" + sufixo, "Peito", (x, -0.46, 0.96),
         (x, -0.48, 0.56), 0.32),
        ("Antebraco" + sufixo, "Ombro" + sufixo,
         (x, -0.48, 0.56), (x, -0.52, 0.20), 0.27),
        ("PataDianteira" + sufixo,
         "Antebraco" + sufixo, (x, -0.52, 0.20),
         (x, -0.76, 0.09), 0.24),
        ("Coxa" + sufixo, "Quadril",
         (lado * 0.47, 0.52, 0.98),
         (lado * 0.48, 0.62, 0.58), 0.36),
        ("Canela" + sufixo, "Coxa" + sufixo,
         (lado * 0.48, 0.62, 0.58),
         (lado * 0.46, 0.52, 0.20), 0.28),
        ("PataTraseira" + sufixo, "Canela" + sufixo,
         (lado * 0.46, 0.52, 0.20),
         (lado * 0.46, 0.26, 0.09), 0.24),
    ]


def esqueleto():
    bpy.ops.object.armature_add(
        enter_editmode=True, location=(0, 0, 0))
    arm = bpy.context.active_object
    arm.name = "EsqueletoUrso"
    eb = arm.data.edit_bones
    eb.remove(eb[0])
    for nome, pai, cabeca, cauda, _raio in OSSOS:
        osso = eb.new(nome)
        osso.head = cabeca
        osso.tail = cauda
        if pai:
            osso.parent = eb[pai]
            osso.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def _dist_segmento(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab)
                     / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length


def pesos(obj, arm, fixos=None):
    """Pesos por distancia aos segmentos dos ossos,
    maximo 4 influencias, normalizados. fixos:
    {nome_osso: peso} forca destino (detalhes)."""
    grupos = {nome: obj.vertex_groups.new(name=nome)
              for nome, *_ in OSSOS}
    segmentos = [(nome, Vector(cab), Vector(cau), raio)
                 for nome, _p, cab, cau, raio in OSSOS]
    for v in obj.data.vertices:
        if fixos:
            influencias = list(fixos.items())
        else:
            influencias = []
            for nome, a, b, raio in segmentos:
                d = _dist_segmento(v.co, a, b)
                w = math.exp(-((d / raio) ** 2) * 2.2)
                if w > 0.01:
                    influencias.append((nome, w))
            influencias.sort(key=lambda t: -t[1])
            influencias = influencias[:4]
        total = sum(w for _n, w in influencias) or 1.0
        for nome, w in influencias:
            grupos[nome].add([v.index], w / total,
                             "REPLACE")
    mod = obj.modifiers.new("Esqueleto", "ARMATURE")
    mod.object = arm
    obj.parent = arm


def pesos_focinho(obj, arm):
    grupos = {nome: obj.vertex_groups.new(name=nome)
              for nome, *_ in OSSOS}
    for v in obj.data.vertices:
        # Parte de cima segue a cabeca; a de baixo
        # acompanha a mandibula ao abrir.
        t = max(0.0, min(1.0, (1.14 - v.co.z) / 0.22))
        grupos["Cabeca"].add([v.index], 1.0 - t * 0.75,
                             "REPLACE")
        grupos["MandibulaOsso"].add(
            [v.index], t * 0.75, "REPLACE")
    mod = obj.modifiers.new("Esqueleto", "ARMATURE")
    mod.object = arm
    obj.parent = arm


# --- Animacoes -----------------------------------
def _eixo_local(arm, pb, eixo_mundo):
    rot = (arm.matrix_world
           @ pb.bone.matrix_local).to_3x3()
    return (rot.inverted()
            @ Vector(eixo_mundo)).normalized()


def rodar(arm, nome, eixo, graus):
    pb = arm.pose.bones[nome]
    pb.rotation_mode = "QUATERNION"
    q = Quaternion(_eixo_local(arm, pb, eixo),
                   math.radians(graus))
    pb.rotation_quaternion = q @ pb.rotation_quaternion


def deslocar(arm, nome, delta_mundo):
    pb = arm.pose.bones[nome]
    rot = (arm.matrix_world
           @ pb.bone.matrix_local).to_3x3()
    pb.location = pb.location + (
        rot.inverted() @ Vector(delta_mundo))


def limpar_pose(arm):
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
        pb.scale = Vector((1, 1, 1))


def chave(arm, quadro):
    for pb in arm.pose.bones:
        pb.keyframe_insert("rotation_quaternion",
                           frame=quadro)
        pb.keyframe_insert("location", frame=quadro)


def nova_acao(arm, nome):
    limpar_pose(arm)
    acao = bpy.data.actions.new(nome)
    acao.use_fake_user = True
    if not arm.animation_data:
        arm.animation_data_create()
    arm.animation_data.action = acao
    return acao


X = (1, 0, 0)
Y = (0, 1, 0)
Z = (0, 0, 1)


def anim_idle(arm):
    nova_acao(arm, "Idle")
    for quadro, fase in ((1, 0.0), (13, 1.0),
                         (25, 0.0), (37, -1.0),
                         (49, 0.0)):
        limpar_pose(arm)
        rodar(arm, "Peito", X, fase * 2.2)
        rodar(arm, "Cabeca", X, fase * 2.6)
        rodar(arm, "Cabeca", Z, fase * 3.0)
        rodar(arm, "Cauda1", Z, fase * 10.0)
        rodar(arm, "Cauda2", Z, fase * 14.0)
        if quadro == 25:
            rodar(arm, "OrelhaEsq", X, -16.0)
        deslocar(arm, "Quadril", (0, 0, fase * 0.008))
        chave(arm, quadro)


def anim_andar(arm):
    nova_acao(arm, "Andar")
    pernas = [("OmbroEsq", "AntebracoEsq",
               "PataDianteiraEsq", 0.0),
              ("CoxaDir", "CanelaDir",
               "PataTraseiraDir", 0.0),
              ("OmbroDir", "AntebracoDir",
               "PataDianteiraDir", math.pi),
              ("CoxaEsq", "CanelaEsq",
               "PataTraseiraEsq", math.pi)]
    for quadro in range(1, 26, 4):
        t = (quadro - 1) / 24.0 * math.tau
        limpar_pose(arm)
        for alto, baixo, pata, fase in pernas:
            balanco = math.sin(t + fase)
            rodar(arm, alto, X, balanco * 34.0)
            dobra = max(0.0, math.sin(t + fase - 0.9))
            rodar(arm, baixo, X, -dobra * 30.0)
            rodar(arm, pata, X, balanco * 12.0)
        rodar(arm, "Coluna", Y, math.sin(t) * 3.2)
        rodar(arm, "Peito", Y, math.sin(t) * 2.4)
        rodar(arm, "Cabeca", X, math.sin(t * 2) * 3.4)
        rodar(arm, "Cauda1", Z, math.sin(t) * 9.0)
        deslocar(arm, "Quadril",
                 (0, 0, abs(math.sin(t)) * 0.035))
        chave(arm, quadro)


def pose_bipede(arm, t):
    # t 0 quadrupede -> 1 bipede (folha 2,85 m).
    limpar_pose(arm)
    rodar(arm, "Quadril", X, -88.0 * t)
    rodar(arm, "Coluna", X, -2.0 * t)
    rodar(arm, "Pescoco", X, 40.0 * t)
    rodar(arm, "Cabeca", X, 44.0 * t)
    for sufixo in ("Esq", "Dir"):
        # Traseiras compensam para ficar verticais.
        rodar(arm, "Coxa" + sufixo, X, 84.0 * t)
        rodar(arm, "Canela" + sufixo, X, -13.0 * t)
        rodar(arm, "PataTraseira" + sufixo, X,
              14.0 * t)
        # Dianteiras viram bracos pendurados.
        rodar(arm, "Ombro" + sufixo, X, 58.0 * t)
        rodar(arm, "Antebraco" + sufixo, X, -14.0 * t)
        lado = -1 if sufixo == "Esq" else 1
        rodar(arm, "Ombro" + sufixo, Y,
              lado * 7.0 * t)
    rodar(arm, "Cauda1", X, 46.0 * t)
    deslocar(arm, "Quadril",
             (0, 0.38 * t, -0.02 * t))


def anim_bipede(arm):
    nova_acao(arm, "Bipede")
    for quadro, t in ((1, 0.0), (10, 0.45),
                      (19, 0.85), (25, 1.0),
                      (37, 1.0)):
        pose_bipede(arm, t)
        if quadro == 37:
            rodar(arm, "Cabeca", Z, 8.0)
            rodar(arm, "OrelhaDir", X, -12.0)
        chave(arm, quadro)


def anim_rugido(arm):
    nova_acao(arm, "Rugido")
    for quadro, t in ((1, 0.0), (9, 0.35), (15, 1.0),
                      (25, 1.0), (33, 0.25),
                      (41, 0.0)):
        limpar_pose(arm)
        rodar(arm, "Peito", X, -7.0 * t)
        rodar(arm, "Pescoco", X, -13.0 * t)
        rodar(arm, "Cabeca", X, -17.0 * t)
        rodar(arm, "MandibulaOsso", X, 34.0 * t)
        rodar(arm, "OrelhaEsq", X, 20.0 * t)
        rodar(arm, "OrelhaDir", X, 20.0 * t)
        for sufixo in ("Esq", "Dir"):
            rodar(arm, "Ombro" + sufixo, X, 7.0 * t)
        deslocar(arm, "Quadril", (0, 0.03 * t,
                                   0.05 * t))
        chave(arm, quadro)


def anim_dormir(arm):
    nova_acao(arm, "Dormir")
    for quadro, t, respira in ((1, 0.0, 0.0),
                               (13, 0.65, 0.0),
                               (25, 1.0, 0.0),
                               (37, 1.0, 1.0),
                               (49, 1.0, 0.0),
                               (61, 1.0, 1.0)):
        limpar_pose(arm)
        deslocar(arm, "Quadril",
                 (0, 0.10 * t, -0.40 * t))
        rodar(arm, "Quadril", Y, 9.0 * t)
        rodar(arm, "Coluna", X, 8.0 * t)
        rodar(arm, "Pescoco", X, 16.0 * t)
        rodar(arm, "Cabeca", X, 18.0 * t)
        rodar(arm, "Cabeca", Z, 14.0 * t)
        for sufixo in ("Esq", "Dir"):
            rodar(arm, "Ombro" + sufixo, X, -52.0 * t)
            rodar(arm, "Antebraco" + sufixo, X,
                  58.0 * t)
            rodar(arm, "Coxa" + sufixo, X, 48.0 * t)
            rodar(arm, "Canela" + sufixo, X, -62.0 * t)
        rodar(arm, "Peito", X, respira * 2.4)
        rodar(arm, "OrelhaEsq", X, 10.0 * t)
        rodar(arm, "OrelhaDir", X, 10.0 * t)
        chave(arm, quadro)


# --- LOD e colisao -------------------------------
def lod(corpo_obj, arm, nome, ratio):
    copia = corpo_obj.copy()
    copia.data = corpo_obj.data.copy()
    copia.name = nome
    bpy.context.collection.objects.link(copia)
    dec = copia.modifiers.new("LOD", "DECIMATE")
    dec.decimate_type = "COLLAPSE"
    dec.ratio = ratio
    dec.use_collapse_triangulate = True
    # Manter o modificador de esqueleto por ultimo.
    bpy.context.view_layer.objects.active = copia
    bpy.ops.object.modifier_move_to_index(
        modifier=dec.name, index=0)
    bpy.ops.object.modifier_apply(modifier=dec.name)
    return copia


def proxy_colisao(nome, centro, raio, escala):
    obj = esfera(nome, raio, centro, "PelagemMarrom",
                 escala=escala)
    obj.name = nome + "-colonly"
    obj.data.materials.clear()
    return obj


def metricas(obj):
    tris = sum(len(p.vertices) - 2
               for p in obj.data.polygons)
    return {"triangulos": tris,
            "vertices": len(obj.data.vertices),
            "superficies": len(obj.data.materials)}


def dims_mundo(objs):
    dg = bpy.context.evaluated_depsgraph_get()
    pontos = []
    for obj in objs:
        ev = obj.evaluated_get(dg)
        malha = ev.to_mesh()
        pontos += [ev.matrix_world @ v.co
                   for v in malha.vertices]
        ev.to_mesh_clear()
    return {
        "dimensoes": [round(max(c[i] for c in pontos)
                            - min(c[i] for c in pontos),
                            3) for i in range(3)],
        "min": [round(min(c[i] for c in pontos), 3)
                for i in range(3)],
        "max": [round(max(c[i] for c in pontos), 3)
                for i in range(3)],
    }


def main():
    limpar()
    corpo_obj = corpo()
    foc = focinho()
    mand = mandibula()
    det = detalhes()
    uv_e_destino(corpo_obj, "PelagemMarrom")
    uv_e_destino(foc, "BegeFocinho")
    uv_e_destino(mand, "BegeFocinho")
    uv_e_destino(det["Barriga"], "BegeFocinho")
    uv_e_destino(det["Nariz"], "EscuroGarras")
    # Olhos juntam escuro + bege claro + bege: destino
    # por slot de material.
    uv_e_destino(det["Olhos"], "EscuroGarras")
    malha = det["Olhos"].data
    uv2 = malha.uv_layers[1]
    for pol in malha.polygons:
        slot = malha.materials[pol.material_index]
        reg, mod = DESTINOS[slot.name]
        for li in pol.loop_indices:
            uv2.data[li].uv = (reg, mod)
    uv_e_destino(det["Garras"], "EscuroGarras")

    arm = esqueleto()
    pesos(corpo_obj, arm)
    pesos_focinho(foc, arm)
    pesos(mand, arm, fixos={"MandibulaOsso": 1.0})
    pesos(det["Barriga"], arm)
    pesos(det["Nariz"], arm, fixos={"Cabeca": 1.0})
    pesos(det["Olhos"], arm, fixos={"Cabeca": 1.0})
    pesos(det["Garras"], arm)

    anim_idle(arm)
    anim_andar(arm)
    anim_bipede(arm)
    anim_rugido(arm)
    anim_dormir(arm)
    limpar_pose(arm)
    if arm.animation_data:
        arm.animation_data.action = None

    lod1 = lod(corpo_obj, arm, "Corpo_LOD1", 0.42)
    lod2 = lod(corpo_obj, arm, "Corpo_LOD2", 0.16)
    corpo_obj.name = "Corpo_LOD0"

    col1 = proxy_colisao("ColisaoCorpo",
                         (0, -0.05, 1.02), 0.62,
                         (0.95, 1.55, 1.05))
    col2 = proxy_colisao("ColisaoCabeca",
                         (0, -0.95, 1.28), 0.42,
                         (1.0, 1.05, 0.95))

    bpy.context.view_layer.update()
    visiveis = [corpo_obj, foc, mand] + list(det.values())
    relatorio = {o.name: metricas(o)
                 for o in visiveis + [lod1, lod2]}
    relatorio["_quadrupede"] = dims_mundo(visiveis)
    # Medir bipede avaliando a pose final.
    pose_bipede(arm, 1.0)
    bpy.context.view_layer.update()
    relatorio["_bipede"] = dims_mundo(visiveis)
    limpar_pose(arm)
    bpy.context.view_layer.update()
    relatorio["_ossos"] = [n for n, *_ in OSSOS]
    relatorio["_animacoes"] = [
        a.name for a in bpy.data.actions]

    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o.data.uv_layers:
            o.data.uv_layers.active = o.data.uv_layers[0]
    bpy.ops.object.select_all(action="SELECT")
    glb = os.path.join(SAIDA, "urso_max.glb")
    bpy.ops.export_scene.gltf(
        filepath=glb, export_format="GLB",
        export_apply=True, export_yup=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_skins=True,
        export_vertex_color="ACTIVE",
        export_tangents=True)
    blend = os.path.join(SAIDA, "urso_max.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)
    relatorio["_arquivos"] = {
        "glb_bytes": os.path.getsize(glb),
        "blend_bytes": os.path.getsize(blend)}
    print("METRICAS_URSO_MAX " + json.dumps(relatorio))


main()
