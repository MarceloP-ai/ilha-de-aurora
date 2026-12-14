"""Abrigo em caverna -- modelagem no Blender (laboratorio).

Teste do metodo recomendado para estruturas organicas
(2026-12-14): modelar fora do Godot e importar em GLB,
em vez de montar a casca vertice a vertice em GDScript.
A folha do Marcelo (389671_11_vlhd.png) manda nas medidas
e nos destinos de textura:

  largura 4,60 m, profundidade 4,80 m, altura 3,80 m,
  entrada 2,90 m, profundidade interior 4,20 m.
  Teto/paredes/fundo: rocha azul-cinza. Borda do teto e
  pedras de borda: rocha com musgo. Piso: pedra rustica
  clara. Arco/postes: madeira rustica. Interior: rocha
  escura.

A casca rochosa e UMA peca: cubo subdividido e suavizado,
deslocado com ruido (contorno organico da referencia),
cavidade interior e boca em arco cortadas com Boolean,
decimada para low-poly mobile. Arco de madeira, piso e
pedras de borda sao objetos separados por funcao. A
colisao proposta e simplificada: caixas invisiveis com
sufixo -colonly, que o Godot transforma em colisores na
importacao, sem custo de fisica da malha detalhada.

Os destinos de textura viajam na UV2
(TEXCOORD_1 do glTF): x = regiao do atlas, y = modo,
os mesmos codigos do shader continuo do laboratorio.
Cor de vertice nao serve: o Godot multiplica-a no
material embutido e tinge as pedras de vermelho. No Godot a textura das amostras e
aplicada por cima em projecao triplanar continua; o
GLB tambem leva as texturas embutidas nos materiais,
para abrir certo em qualquer visualizador.

Uso (bpy headless):
  python tools/modelar_caverna_blender.py <raiz_projeto>
Saida: laboratorio_visual/ilha/caverna_glb/
  abrigo_caverna.glb (+ .blend editavel)
Convencao: frente da caverna para -Y no Blender, que o
exportador glTF converte para +Z no Godot. Metros.
"""
import json
import math
import os
import sys

import bpy
from mathutils import Vector, noise

RAIZ = os.path.abspath(sys.argv[-1])
SAIDA = os.path.join(
    RAIZ, "laboratorio_visual", "ilha", "caverna_glb")
TEX = os.path.join(RAIZ, "materiais", "texturas")
os.makedirs(SAIDA, exist_ok=True)

# Medidas da folha.
LARG, PROF, ALT = 4.60, 4.80, 3.80
ENTRADA = 2.90
INTERIOR_PROF = 4.20
INTERIOR_LARG = 3.40
INTERIOR_TETO = 3.00


def limpar():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for bloco in (bpy.data.meshes, bpy.data.materials,
                  bpy.data.cameras, bpy.data.lights):
        for item in list(bloco):
            if item.users == 0:
                bloco.remove(item)


def material(nome, textura, cor=(1, 1, 1, 1)):
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.94
    bsdf.inputs["Base Color"].default_value = cor
    if textura:
        caminho = os.path.join(TEX, textura)
        img = bpy.data.images.load(caminho)
        no = mat.node_tree.nodes.new("ShaderNodeTexImage")
        no.image = img
        uvno = mat.node_tree.nodes.new("ShaderNodeUVMap")
        uvno.uv_map = "UVMap"
        mat.node_tree.links.new(
            uvno.outputs["UV"], no.inputs["Vector"])
        mat.node_tree.links.new(
            no.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def aplicar(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(
        location=True, rotation=True, scale=True)
    obj.select_set(False)


def caixa(nome, tamanho, pos, mat=None, bevel=0.0, rot=None):
    bpy.ops.mesh.primitive_cube_add(location=pos)
    obj = bpy.context.active_object
    obj.name = nome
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
    if mat:
        obj.data.materials.append(mat)
    return obj


def prisma_arco(nome, meia_larg, pe_direito, y0, y1, z0=0.0):
    """Prisma com perfil em arco (cortador da cavidade)."""
    pontos = [(-meia_larg, z0), (-meia_larg, pe_direito)]
    passos = 14
    for i in range(1, passos):
        ang = math.pi - math.pi * i / passos
        pontos.append((meia_larg * math.cos(ang),
                       pe_direito + meia_larg * math.sin(ang)))
    pontos.append((meia_larg, pe_direito))
    pontos.append((meia_larg, z0))
    verts, faces = [], []
    for y in (y0, y1):
        for (x, z) in pontos:
            verts.append((x, y, z))
    n = len(pontos)
    for i in range(n):
        j = (i + 1) % n
        faces.append((i, j, j + n, i + n))
    faces.append(tuple(reversed(range(n))))
    faces.append(tuple(range(n, 2 * n)))
    malha = bpy.data.meshes.new(nome)
    malha.from_pydata(verts, [], faces)
    malha.update()
    obj = bpy.data.objects.new(nome, malha)
    bpy.context.collection.objects.link(obj)
    return obj


def boolean_diferenca(alvo, cortador):
    mod = alvo.modifiers.new("Corte", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.solver = "EXACT"
    mod.object = cortador
    bpy.context.view_layer.objects.active = alvo
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(cortador, do_unlink=True)


def suave(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def casca_rochosa(mat):
    # Bloco base um pouco maior: a subdivisao suavizada
    # encolhe os cantos; no fim normaliza-se a AABB.
    bpy.ops.mesh.primitive_cube_add(
        location=(0, 0, ALT / 2.0))
    obj = bpy.context.active_object
    obj.name = "EstruturaRochosa"
    obj.dimensions = (LARG * 1.10, PROF * 1.06, ALT * 1.04)
    aplicar(obj)
    # Creases na base e nos cantos verticais: sem isto a
    # subdivisao arredonda o fundo como uma esfera e as
    # paredes baixas ficam finas demais para a cavidade.
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    camada = bm.edges.layers.float.new("crease_edge")
    for e in bm.edges:
        zs = [v.co.z for v in e.verts]
        xs = [abs(v.co.x) for v in e.verts]
        ys = [abs(v.co.y) for v in e.verts]
        if max(zs) < 0.05:
            e[camada] = 1.0
        elif min(xs) > 2.0 and min(ys) > 2.0:
            e[camada] = 0.55
    bm.to_mesh(obj.data)
    bm.free()
    sub = obj.modifiers.new("Subdiv", "SUBSURF")
    sub.levels = 4
    bpy.ops.object.modifier_apply(modifier=sub.name)

    # Contorno organico: ruido ao longo da direcao radial,
    # afunilamento para cima e perfil lateral da folha
    # (fachada larga, pico atras dela, fundo mais baixo).
    for v in obj.data.vertices:
        p = v.co
        perfil = 0.95 + 0.05 * suave((p.y + 2.4) / 1.6) \
            - 0.13 * suave((p.y - 0.6) / 1.8)
        p.z *= perfil
        p.x *= 1.0 - 0.26 * suave((p.z - 1.1) / 2.7)
        radial = Vector((p.x, p.y * 0.7, (p.z - 1.4) * 0.55))
        if radial.length > 0.001:
            radial.normalize()
        n = noise.noise(Vector((p.x * 0.55, p.y * 0.55,
                                p.z * 0.55)) + Vector((7.3, 2.1, 4.7)))
        n2 = noise.noise(Vector((p.x * 1.6, p.y * 1.6,
                                 p.z * 1.6)) + Vector((1.2, 8.4, 3.3)))
        forca = suave((p.z - 0.12) / 0.55)
        p += radial * (n * 0.42 + n2 * 0.14) * forca
        if p.z < 0.02:
            p.z = 0.02 * max(0.0, p.z) / 0.02 if p.z > 0 else 0.0
    obj.data.update()

    # Normaliza a AABB para as medidas exatas da folha.
    xs = [v.co.x for v in obj.data.vertices]
    ys = [v.co.y for v in obj.data.vertices]
    zs = [v.co.z for v in obj.data.vertices]
    for v in obj.data.vertices:
        v.co.x = (v.co.x - (min(xs) + max(xs)) / 2.0) \
            * LARG / (max(xs) - min(xs))
        v.co.y = (v.co.y - (min(ys) + max(ys)) / 2.0) \
            * PROF * 1.021 / (max(ys) - min(ys))  # compensa o corte da boca
        v.co.z = (v.co.z - min(zs)) * ALT / (max(zs) - min(zs))
    obj.data.update()

    # Cavidade interior oca e boca em arco na fachada (-Y).
    meia = INTERIOR_LARG / 2.0
    pe = INTERIOR_TETO - meia
    y_frente = -INTERIOR_PROF / 2.0
    y_fundo = INTERIOR_PROF / 2.0
    boolean_diferenca(obj, prisma_arco(
        "Cavidade", meia, pe, y_frente, y_fundo, z0=-0.2))
    boolean_diferenca(obj, prisma_arco(
        "Boca", 1.18, ENTRADA - 1.18 + 0.12,
        -PROF / 2.0 - 0.6, y_frente + 0.05, z0=-0.2))

    # Low-poly mobile: decima para ~1.600 triangulos facetados.
    tris = sum(len(p.vertices) - 2
               for p in obj.data.polygons)
    dec = obj.modifiers.new("Decimate", "DECIMATE")
    dec.ratio = min(1.0, 1600.0 / max(1, tris))
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=dec.name)
    # Facetado low-poly: le rocha na familia do jogo e
    # a textura pixelada assenta nas facetas.
    for p in obj.data.polygons:
        p.use_smooth = False
    # O Boolean deixa um slot vazio com todas as faces;
    # limpa antes de atribuir a rocha.
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return obj


def destino(obj, regiao, modo, interior=None,
            por_material=None):
    """UV2 com o destino de textura da folha.

    x = regiao do atlas, y = modo. Atencao: o
    exportador glTF inverte o V, por isso no GLB fica
    y = 1 - modo e o shader decodifica (modo = 1 - UV2.y);
    sem isso cada destino caia no ramo errado do shader
    (auditoria de texturas de 2026-12-14). Se `interior` for uma
    funcao(face)->bool, essas faces levam a regiao 4
    (parede interna, rocha escura sem musgo).
    `por_material` mapeia slot -> (regiao, modo).
    """
    malha = obj.data
    if len(malha.uv_layers) == 1:
        malha.uv_layers.new(name="UV2")
    uv2 = malha.uv_layers[1]
    for pol in malha.polygons:
        reg, mod = regiao, modo
        if por_material and pol.material_index in por_material:
            reg, mod = por_material[pol.material_index]
        if interior and interior(pol):
            reg = 4.0
        for li in pol.loop_indices:
            uv2.data[li].uv = (reg, mod)


def uv_inteligente(obj):
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15,
                             island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.select_set(False)


def arco_entrada(mat_madeira, mat_rocha):
    pecas = []
    y = -2.02  # recuado dentro da boca, sem atravessar
    for lado in (-1, 1):
        pecas.append(caixa(
            "Poste", (0.24, 0.24, ENTRADA - 0.22),
            (lado * 1.02, y, (ENTRADA - 0.22) / 2.0),
            mat_madeira, bevel=0.03))
        pecas.append(caixa(
            "Escora", (0.16, 0.16, 1.15),
            (lado * 0.72, y, ENTRADA - 0.72),
            mat_madeira, bevel=0.025,
            rot=(0, lado * math.radians(42), 0)))
        pecas.append(caixa(
            "PedraBase", (0.55, 0.55, 0.42),
            (lado * 1.28, y - 0.05, 0.21),
            mat_rocha, bevel=0.10))
    pecas.append(caixa(
        "Viga", (2.28, 0.26, 0.24),
        (0, y, ENTRADA - 0.12), mat_madeira, bevel=0.03))
    for lado in (-1, 1):
        bpy.ops.mesh.primitive_cylinder_add(
            radius=0.055, depth=0.34,
            location=(lado * 1.02, y, ENTRADA - 0.12),
            rotation=(math.radians(90), 0, 0))
        cavilha = bpy.context.active_object
        cavilha.name = "Cavilha"
        aplicar(cavilha)
        cavilha.data.materials.append(mat_madeira)
        pecas.append(cavilha)
    bpy.ops.object.select_all(action="DESELECT")
    for p in pecas:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pecas[0]
    bpy.ops.object.join()
    arco = bpy.context.active_object
    arco.name = "ArcoEntrada"
    return arco


def pedras_borda(mat):
    pedras = []
    lugares = [(-2.05, -2.15, 0.42), (2.05, -2.1, 0.5),
               (-2.25, -0.9, 0.36), (2.25, -0.7, 0.4),
               (-2.1, 0.9, 0.46), (2.15, 1.1, 0.38),
               (-1.7, 2.2, 0.4), (1.75, 2.25, 0.44),
               (-1.85, -2.35, 0.3), (1.9, -2.3, 0.28)]
    for i, (x, y, r) in enumerate(lugares):
        bpy.ops.mesh.primitive_ico_sphere_add(
            subdivisions=2, radius=r, location=(x, y, r * 0.45))
        pedra = bpy.context.active_object
        pedra.name = "PedraBorda"
        pedra.scale = (1.15, 0.95, 0.72)
        aplicar(pedra)
        centro = Vector((x, y, r * 0.45))
        for v in pedra.data.vertices:
            n = noise.noise(v.co * 2.2 + Vector((i * 3.1, 0, 0)))
            d = v.co - centro
            if d.length > 0:
                v.co += d.normalized() * n * 0.05
            if v.co.z < 0.0:
                v.co.z = 0.0
        for p in pedra.data.polygons:
            p.use_smooth = True
        pedra.data.materials.append(mat)
        pedras.append(pedra)
    bpy.ops.object.select_all(action="DESELECT")
    for p in pedras:
        p.select_set(True)
    bpy.context.view_layer.objects.active = pedras[0]
    bpy.ops.object.join()
    grupo = bpy.context.active_object
    grupo.name = "PedrasMusgoBorda"
    return grupo


def proxies_colisao():
    """Colisao simplificada proposta: 5 caixas -colonly."""
    parede = (LARG - INTERIOR_LARG) / 2.0
    cx = INTERIOR_LARG / 2.0 + parede / 2.0
    caixa("ProxyParedeEsq-colonly",
          (parede, INTERIOR_PROF, INTERIOR_TETO),
          (-cx, 0, INTERIOR_TETO / 2.0))
    caixa("ProxyParedeDir-colonly",
          (parede, INTERIOR_PROF, INTERIOR_TETO),
          (cx, 0, INTERIOR_TETO / 2.0))
    fundo = (PROF - INTERIOR_PROF) / 2.0
    caixa("ProxyFundo-colonly",
          (LARG, fundo, ALT),
          (0, INTERIOR_PROF / 2.0 + fundo / 2.0, ALT / 2.0))
    caixa("ProxyTeto-colonly",
          (INTERIOR_LARG, INTERIOR_PROF, ALT - INTERIOR_TETO),
          (0, 0, (ALT + INTERIOR_TETO) / 2.0))
    caixa("ProxyFachada-colonly",
          (LARG, fundo, ALT - ENTRADA),
          (0, -INTERIOR_PROF / 2.0 - fundo / 2.0,
           (ALT + ENTRADA) / 2.0))


def metricas(obj):
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    pontos = [obj.matrix_world @ v.co
              for v in obj.data.vertices]
    dims = [max(c[i] for c in pontos)
            - min(c[i] for c in pontos) for i in range(3)]
    return {"triangulos": tris,
            "vertices": len(obj.data.vertices),
            "dimensoes": [round(d, 3) for d in dims]}


def main():
    limpar()
    mat_rocha = material("RochaAzulCinza",
                         "caverna_teto_rocha.png")
    mat_musgo = material("RochaMusgo",
                         "caverna_teto_borda_musgo.png")
    mat_piso = material("PedraRusticaClara", "caverna_piso.png")
    mat_madeira = material("MadeiraRustica",
                           "caverna_madeira.png")

    casca = casca_rochosa(mat_rocha)
    uv_inteligente(casca)
    # Repete a amostra: uma ilha UV por parede esticaria
    # a textura; no Godot quem manda e o triplanar.
    for dado in casca.data.uv_layers[0].data:
        dado.uv = (dado.uv.x * 3.0, dado.uv.y * 3.0)

    def eh_interior(pol):
        # Face da cavidade: avancar do centro ao longo da
        # normal entra no perfil em arco da cavidade
        # (auditoria 2026-12-14: o teste antigo, normal a
        # apontar para o eixo, falhava o anel interno da
        # fachada e parte do fundo -- so ~79% da area
        # interior levava a rocha escura).
        q = pol.center + pol.normal * 0.18
        meia = INTERIOR_LARG / 2.0
        if abs(q.x) >= meia or abs(q.y) >= INTERIOR_PROF / 2.0:
            return False
        teto = (INTERIOR_TETO - meia) + math.sqrt(
            max(0.0, meia * meia - q.x * q.x))
        return 0.03 < q.z < teto - 0.02
    destino(casca, 0.0, 0.0, interior=eh_interior)

    arco = arco_entrada(mat_madeira, mat_musgo)
    uv_inteligente(arco)
    destino(arco, 3.0, 2.0,
            por_material={1: (2.0, 0.0)})

    piso = caixa("PisoPedra", (4.50, 4.70, 0.12),
                 (0, 0, 0.0), mat_piso, bevel=0.04)
    uv_inteligente(piso)
    for dado in piso.data.uv_layers[0].data:
        dado.uv = (dado.uv.x * 2.4, dado.uv.y * 2.4)
    destino(piso, 1.0, 1.0)

    pedras = pedras_borda(mat_musgo)
    uv_inteligente(pedras)
    destino(pedras, 2.0, 0.0)

    proxies_colisao()

    for o in bpy.context.scene.objects:
        if o.type == "MESH" and o.data.uv_layers:
            o.data.uv_layers.active = o.data.uv_layers[0]
    bpy.ops.object.select_all(action="SELECT")
    glb = os.path.join(SAIDA, "abrigo_caverna.glb")
    bpy.ops.export_scene.gltf(
        filepath=glb, export_format="GLB",
        export_apply=True, export_yup=True,
        export_vertex_color="NONE")
    blend = os.path.join(SAIDA, "abrigo_caverna.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend)

    relatorio = {o.name: metricas(o)
                 for o in bpy.context.scene.objects
                 if o.type == "MESH"}
    relatorio["_arquivos"] = {
        "glb_bytes": os.path.getsize(glb),
        "blend_bytes": os.path.getsize(blend)}
    print("METRICAS_CAVERNA_GLB " + json.dumps(relatorio))


main()
