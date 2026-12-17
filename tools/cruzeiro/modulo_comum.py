"""Modulo comum de modelagem por script (Ilha de Aurora).

Funcoes repetidas do ciclo: cena limpa, material com textura e
cor de vertice, objeto a partir de verts/faces/UV/cores com
varios materiais, triangulacao e exportacao GLB Y-up.
Importar bpy ANTES deste modulo (registra bmesh/mathutils).
"""
import os

import bpy
import bmesh


def cena_limpa():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(nome, textura=None, cor=(1, 1, 1, 1), rugosidade=0.95,
             especular=0.03):
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    nos = mat.node_tree.nodes
    lig = mat.node_tree.links
    bsdf = nos["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rugosidade
    bsdf.inputs["Specular IOR Level"].default_value = especular
    if textura:
        tex = nos.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(os.path.abspath(textura))
        tex.interpolation = "Closest"
        tex.extension = "REPEAT"
        # Cor de vertice multiplica a textura (sombra por camada).
        vc = nos.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        mix = nos.new("ShaderNodeMixRGB")
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        lig.new(tex.outputs["Color"], mix.inputs[1])
        lig.new(vc.outputs["Color"], mix.inputs[2])
        lig.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        # Sem textura (atlas partilhado em producao): a cor de
        # vertice continua a multiplicar, para o GLB exportar
        # COLOR_0 e o shader do atlas aplicar a sombra por peca.
        vc = nos.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        mix = nos.new("ShaderNodeMixRGB")
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        mix.inputs[1].default_value = cor
        lig.new(vc.outputs["Color"], mix.inputs[2])
        lig.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


class Geometria:
    """Acumula verts/faces/UV/cores/material por face."""

    def __init__(self):
        self.verts = []
        self.faces = []       # tuplas de indices
        self.uvs = []         # por canto de face
        self.cores = []       # por vertice
        self.materiais = []   # indice de material por face

    def vert(self, p, cor=(1, 1, 1)):
        self.verts.append(tuple(p))
        self.cores.append(tuple(cor))
        return len(self.verts) - 1

    def face(self, indices, uvs, material_idx=0):
        self.faces.append(tuple(indices))
        self.uvs.append(list(uvs))
        self.materiais.append(material_idx)

    def tris(self):
        return sum(len(f) - 2 for f in self.faces)


def objeto(nome, geo, materiais):
    """Cria objeto com pivo na origem, triangula e devolve-o."""
    mesh = bpy.data.meshes.new(nome)
    mesh.from_pydata(geo.verts, [], geo.faces)
    mesh.update()
    for mat in materiais:
        mesh.materials.append(mat)
    for poly, mi in zip(mesh.polygons, geo.materiais):
        poly.material_index = mi
        poly.use_smooth = False
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for poly, uvs in zip(mesh.polygons, geo.uvs):
        for loop_idx, uv in zip(poly.loop_indices, uvs):
            uv_layer.data[loop_idx].uv = uv
    cor_layer = mesh.color_attributes.new(
        name="Col", type="FLOAT_COLOR", domain="POINT")
    for i, cor in enumerate(geo.cores):
        cor_layer.data[i].color = (cor[0], cor[1], cor[2], 1.0)
    obj = bpy.data.objects.new(nome, mesh)
    bpy.context.collection.objects.link(obj)
    # Triangular antes de exportar (regra do ciclo).
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    return obj


def exportar_glb(caminho, objetos):
    for obj in bpy.context.scene.objects:
        obj.select_set(obj in objetos)
    bpy.context.view_layer.objects.active = objetos[0]
    bpy.ops.export_scene.gltf(
        filepath=os.path.abspath(caminho),
        export_format="GLB",
        export_apply=True,      # transformacoes aplicadas
        export_yup=True,        # Y para cima no Godot
        export_cameras=False,   # sem luzes/cameras
        export_lights=False,
        use_selection=True,
    )
    return os.path.getsize(caminho)


def dimensoes(objetos):
    """AABB conjunta em coordenadas Blender (x, y, z-up)."""
    mins = [1e9] * 3
    maxs = [-1e9] * 3
    for obj in objetos:
        for v in obj.data.vertices:
            p = obj.matrix_world @ v.co
            for i in range(3):
                mins[i] = min(mins[i], p[i])
                maxs[i] = max(maxs[i], p[i])
    return mins, maxs
