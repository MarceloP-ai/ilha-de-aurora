"""Reparo dos destinos de textura no GLB da caverna.

Auditoria de 2026-12-14 (o Marcelo viu a madeira sem
textura): o exportador glTF inverte o V de todas as UVs,
por isso o modo gravado na UV2 pelo Blender chegava ao
shader como 1 - modo e cada destino caia no ramo errado
(madeira com musgo, casca com textura do piso, piso com
rocha do teto, pedras com textura do piso, interior sem
rocha escura). A correcao principal esta no shader
(modo = 1 - UV2.y); este reparo trata do segundo defeito:
a deteccao de interior do script de modelagem falhava o
anel interno da fachada (~21% da area interior sem a
regiao 4, rocha escura). Sem Blender na maquina para
reexportar, o GLB e reparado aqui: a primitiva da casca
e desindexada e cada triangulo cuja normal avanca para
dentro do perfil em arco da cavidade leva regiao 4.
O script de modelagem ja tem a deteccao corrigida para a
proxima exportacao; o .blend ao lado continua com a UV2
antiga ate la.

Uso: python3 tools/corrigir_destinos_caverna_glb.py <raiz>
"""
import json
import math
import os
import struct
import sys

RAIZ = os.path.abspath(sys.argv[-1])
GLB = os.path.join(RAIZ, "laboratorio_visual", "ilha",
                   "caverna_glb", "abrigo_caverna.glb")
# Cavidade em coordenadas glTF (x, y=altura, z=-y_blender):
# largura interior 3,40, profundidade 4,20, teto em arco
# com pe-direito 1,30 (medidas da folha).
MEIA_LARG = 1.70
MEIA_PROF = 2.10
PE_DIREITO = 1.30


def ler_glb(caminho):
    dados = open(caminho, "rb").read()
    assert dados[:4] == b"glTF"
    tam_json = struct.unpack("<I", dados[12:16])[0]
    gltf = json.loads(dados[20:20 + tam_json])
    resto = dados[20 + tam_json:]
    tam_bin = struct.unpack("<I", resto[:4])[0]
    assert resto[4:8] == b"BIN\x00"
    return gltf, bytearray(resto[8:8 + tam_bin])


def acessor(gltf, buf, indice):
    a = gltf["accessors"][indice]
    vista = gltf["bufferViews"][a["bufferView"]]
    inicio = vista.get("byteOffset", 0) + a.get("byteOffset", 0)
    comp = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
    fmt = {5126: "f", 5123: "H", 5125: "I"}[a["componentType"]]
    passo = vista.get("byteStride", struct.calcsize(fmt) * comp)
    return [struct.unpack_from("<" + fmt * comp, buf,
                               inicio + k * passo)
            for k in range(a["count"])]


def dentro_cavidade(q):
    if abs(q[0]) >= MEIA_LARG or abs(q[2]) >= MEIA_PROF:
        return False
    teto = PE_DIREITO + math.sqrt(
        max(0.0, MEIA_LARG ** 2 - q[0] ** 2))
    return 0.03 < q[1] < teto - 0.02


def main():
    gltf, buf = ler_glb(GLB)
    nomes = {n["mesh"]: n["name"] for n in gltf["nodes"]
             if "mesh" in n}

    # Tabela de destinos tal como estao no GLB (UV2.y ja
    # invertido pelo exportador: modo = 1 - y).
    print("Destinos no GLB (regiao, 1-modo):")
    for i, malha in enumerate(gltf["meshes"]):
        for prim in malha["primitives"]:
            if "TEXCOORD_1" not in prim["attributes"]:
                continue
            uv2 = acessor(gltf, buf,
                          prim["attributes"]["TEXCOORD_1"])
            pares = {}
            for u, v in uv2:
                pares[(round(u), round(v))] = \
                    pares.get((round(u), round(v)), 0) + 1
            mat = gltf["materials"][prim["material"]]["name"]
            print(" ", nomes.get(i), mat, pares)

    # Casca: desindexar e marcar o interior inteiro.
    indice_casca = [i for i, n in nomes.items()
                    if n == "EstruturaRochosa"][0]
    prim = gltf["meshes"][indice_casca]["primitives"][0]
    pos = acessor(gltf, buf, prim["attributes"]["POSITION"])
    nor = acessor(gltf, buf, prim["attributes"]["NORMAL"])
    uv0 = acessor(gltf, buf, prim["attributes"]["TEXCOORD_0"])
    uv2 = acessor(gltf, buf, prim["attributes"]["TEXCOORD_1"])
    idx = [i[0] for i in acessor(gltf, buf, prim["indices"])]

    novos = {"POSITION": [], "NORMAL": [],
             "TEXCOORD_0": [], "TEXCOORD_1": []}
    marcados = 0
    area_interior = area_marcada = 0.0
    for t in range(0, len(idx), 3):
        tri = idx[t:t + 3]
        centro = [sum(pos[i][k] for i in tri) / 3.0
                  for k in range(3)]
        normal = [sum(nor[i][k] for i in tri) / 3.0
                  for k in range(3)]
        comp = math.sqrt(sum(v * v for v in normal)) or 1.0
        normal = [v / comp for v in normal]
        interior = dentro_cavidade(
            [centro[k] + normal[k] * 0.18 for k in range(3)])
        a = [pos[tri[1]][k] - pos[tri[0]][k] for k in range(3)]
        b = [pos[tri[2]][k] - pos[tri[0]][k] for k in range(3)]
        cruz = [a[1] * b[2] - a[2] * b[1],
                a[2] * b[0] - a[0] * b[2],
                a[0] * b[1] - a[1] * b[0]]
        area = math.sqrt(sum(v * v for v in cruz)) / 2.0
        if interior:
            area_interior += area
            area_marcada += area
            if round(uv2[tri[0]][0]) != 4:
                marcados += 1
        for i in tri:
            novos["POSITION"].append(pos[i])
            novos["NORMAL"].append(nor[i])
            novos["TEXCOORD_0"].append(uv0[i])
            # Regiao 4 (rocha escura) no interior; o y
            # mantem-se (1 - modo, modo 0 na casca).
            novos["TEXCOORD_1"].append(
                (4.0, uv2[i][1]) if interior else uv2[i])
    print("Triangulos interiores marcados de novo:", marcados)
    print("Area interior %.2f m2, toda com regiao 4"
          % area_interior)

    # Acrescentar os novos arrays ao fim do buffer e
    # apontar a primitiva para eles, sem indices.
    for atributo, valores in novos.items():
        while len(buf) % 4:
            buf.append(0)
        inicio = len(buf)
        comp = len(valores[0])
        for valor in valores:
            buf += struct.pack("<" + "f" * comp, *valor)
        gltf["bufferViews"].append({
            "buffer": 0, "byteOffset": inicio,
            "byteLength": len(buf) - inicio})
        acessor_antigo = gltf["accessors"][
            prim["attributes"][atributo]]
        novo_acessor = {
            "bufferView": len(gltf["bufferViews"]) - 1,
            "componentType": 5126, "count": len(valores),
            "type": acessor_antigo["type"]}
        if "min" in acessor_antigo:
            novo_acessor["min"] = acessor_antigo["min"]
            novo_acessor["max"] = acessor_antigo["max"]
        gltf["accessors"].append(novo_acessor)
        prim["attributes"][atributo] = len(gltf["accessors"]) - 1
    prim.pop("indices", None)
    gltf["buffers"][0]["byteLength"] = len(buf)

    texto = json.dumps(gltf, separators=(",", ":")).encode()
    while len(texto) % 4:
        texto += b" "
    while len(buf) % 4:
        buf.append(0)
    total = 12 + 8 + len(texto) + 8 + len(buf)
    with open(GLB, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, total))
        f.write(struct.pack("<I4s", len(texto), b"JSON"))
        f.write(texto)
        f.write(struct.pack("<I4s", len(buf), b"BIN\x00"))
        f.write(buf)
    print("GLB reparado:", os.path.getsize(GLB), "bytes")


main()
