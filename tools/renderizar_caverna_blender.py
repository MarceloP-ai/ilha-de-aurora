"""Render de conferencia da caverna no Blender (laboratorio).

Abre o .blend gerado por modelar_caverna_blender.py e
renderiza iso/frente em Cycles CPU, para comparar com as
capturas do Godot. Uso:
  python tools/renderizar_caverna_blender.py <raiz> <pasta_saida>
"""
import math
import os
import sys

import bpy
from mathutils import Vector

RAIZ = os.path.abspath(sys.argv[-2])
SAIDA = os.path.abspath(sys.argv[-1])
blend = os.path.join(RAIZ, "laboratorio_visual", "ilha",
                     "caverna_glb", "abrigo_caverna.blend")
bpy.ops.wm.open_mainfile(filepath=blend)
cena = bpy.context.scene

# Proxies de colisao nao aparecem no render.
for obj in cena.objects:
    if obj.name.endswith("-colonly"):
        obj.hide_render = True

# Chao de relva e ceu simples, como no laboratorio Godot.
bpy.ops.mesh.primitive_plane_add(size=17, location=(0, 0, -0.19))
chao = bpy.context.active_object
mat = bpy.data.materials.new("Relva")
mat.use_nodes = True
mat.node_tree.nodes["Principled BSDF"] \
    .inputs["Base Color"].default_value = (0.16, 0.38, 0.12, 1)
chao.data.materials.append(mat)
mundo = bpy.data.worlds.new("Ceu")
mundo.use_nodes = True
mundo.node_tree.nodes["Background"] \
    .inputs[0].default_value = (0.45, 0.65, 0.85, 1)
mundo.node_tree.nodes["Background"] \
    .inputs[1].default_value = 0.75
cena.world = mundo

sol_data = bpy.data.lights.new("Sol", "SUN")
sol_data.energy = 3.2
sol = bpy.data.objects.new("Sol", sol_data)
sol.rotation_euler = (math.radians(52), 0, math.radians(-42))
cena.collection.objects.link(sol)

cam_data = bpy.data.cameras.new("Cam")
cam_data.type = "ORTHO"
cam = bpy.data.objects.new("Cam", cam_data)
cena.collection.objects.link(cam)
cena.camera = cam

cena.render.engine = "CYCLES"
cena.cycles.samples = 12
cena.cycles.device = "CPU"
cena.render.resolution_x = 960
cena.render.resolution_y = 540
cena.view_settings.view_transform = "AgX"


def apontar(de, para, escala):
    cam.location = de
    direcao = Vector(para) - Vector(de)
    cam.rotation_euler = direcao.to_track_quat("-Z", "Y") \
        .to_euler()
    cam_data.ortho_scale = escala


# Frente da caverna e -Y no Blender.
vistas = {
    "blender_iso": ((-10.5, -10.5, 10.5), (0, 0, 1.2), 8.4),
    "blender_frente": ((0, -15, 2.8), (0, 0, 1.7), 7.4),
    "blender_lateral": ((15, 0, 3.0), (0, 0, 1.6), 7.8),
}
for nome, (de, para, escala) in vistas.items():
    apontar(de, para, escala)
    cena.render.filepath = os.path.join(
        SAIDA, "ilha-de-aurora-caverna-glb-" + nome + ".png")
    bpy.ops.render.render(write_still=True)
    print("RENDER", nome, cena.render.filepath)
