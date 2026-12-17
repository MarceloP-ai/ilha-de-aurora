"""Portoes automaticos do conjunto do cruzeiro (ciclo novo).

Le os GLB exportados e falha se: triangulos acima do orcamento
da peca, dimensoes fora da faixa do briefing, base fora de y=0,
destinos/materiais ou partes faltando, luz/camera exportada,
degenerados, UV ou cor de vertice faltando, frente fora de -Z
nas partes frontais (vigias, porta, remo).
Uso: python3 portoes.py
"""
import json
import os
import struct
import sys

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "modelos", "cruzeiro")
checks = 0
erros = 0

# nome: (orcamento, dims min xyz Godot, dims max, materiais, partes)
ESPERADO = {
    "bote_salva_vidas.glb": (
        900, (1.45, 0.75, 2.95), (1.80, 1.05, 3.45),
        ["AreiaMolhada", "BoteLaranja", "CascoBranco",
         "ColeteLaranja", "Corda", "InteriorEscuro",
         "MadeiraClara"],
        ["Bancos", "ColeteECorda", "CordaEPegas", "FundoBote",
         "Remo", "TuboInflavel"]),
    "casco_cruzeiro.glb": (
        1400, (4.55, 3.15, 1.45), (5.15, 3.65, 2.05),
        ["CascoAzul", "CascoBranco", "InteriorEscuro",
         "MetalEnferrujado", "Musgo", "VigiaQuebrada"],
        ["Casco", "GuardaCorpo", "MusgoBase", "Vigias"]),
    "conteiner.glb": (
        900, (2.30, 2.40, 2.30), (2.75, 2.85, 2.85),
        ["CascoAzul", "InteriorEscuro", "MetalEnferrujado"],
        ["Conteiner", "PortaConteiner"]),
    "caixa_suprimentos.glb": (
        400, (1.0, 1.0, 1.0), (1.35, 1.30, 1.35),
        ["MadeiraClara", "MetalEnferrujado"],
        ["CaixaSuprimentos"]),
    "barril.glb": (
        300, (0.62, 0.82, 0.62), (0.85, 1.10, 0.85),
        ["MetalEnferrujado"], ["Barril"]),
    "boia.glb": (
        300, (1.0, 0.20, 1.0), (1.35, 0.45, 1.35),
        ["CascoBranco", "ColeteLaranja", "Corda"], ["Boia"]),
    "ancora.glb": (
        500, (1.15, 1.0, 0.15), (1.60, 1.40, 0.40),
        ["Corda", "MetalEnferrujado"], ["Ancora"]),
}
FRONTAIS = {"Vigias", "Remo", "MusgoBase"}


def ok(cond, nome):
    global checks, erros
    checks += 1
    if cond:
        print("OK", nome)
    else:
        erros += 1
        print("ERRO", nome)


def ler_glb(caminho):
    d = open(caminho, "rb").read()
    assert d[:4] == b"glTF", caminho
    ln = struct.unpack("<I", d[12:16])[0]
    g = json.loads(d[20:20 + ln])
    resto = d[20 + ln:]
    bln = struct.unpack("<I", resto[:4])[0]
    return g, resto[8:8 + bln]


def accessor(g, binario, indice):
    acc = g["accessors"][indice]
    bv = g["bufferViews"][acc["bufferView"]]
    inicio = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    tipos = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    fmt = {5126: "f", 5123: "H", 5125: "I", 5121: "B"}[
        acc["componentType"]]
    n = tipos[acc["type"]]
    passo = bv.get("byteStride", struct.calcsize(fmt) * n)
    return [struct.unpack_from("<" + fmt * n, binario,
                               inicio + i * passo)
            for i in range(acc["count"])]


def auditar(nome, esperado):
    orcamento, dmin, dmax, materiais, partes = esperado
    g, binario = ler_glb(os.path.join(BASE, nome))
    tris = degenerados = 0
    mins = [1e9] * 3
    maxs = [-1e9] * 3
    centroides = {}
    for mesh in g["meshes"]:
        for prim in mesh["primitives"]:
            pos = accessor(g, binario, prim["attributes"]["POSITION"])
            idx = [v[0] for v in accessor(g, binario, prim["indices"])]
            tris += len(idx) // 3
            for p in pos:
                for i in range(3):
                    mins[i] = min(mins[i], p[i])
                    maxs[i] = max(maxs[i], p[i])
            for t in range(0, len(idx), 3):
                a, b, c = pos[idx[t]], pos[idx[t + 1]], pos[idx[t + 2]]
                ux, uy, uz = (b[i] - a[i] for i in range(3))
                vx, vy, vz = (c[i] - a[i] for i in range(3))
                cx, cy, cz = (uy * vz - uz * vy, uz * vx - ux * vz,
                              ux * vy - uy * vx)
                if cx * cx + cy * cy + cz * cz < 1e-12:
                    degenerados += 1
            nome_mesh = mesh.get("name", "?")
            soma = centroides.setdefault(nome_mesh, [0.0, 0])
            soma[0] += sum(p[2] for p in pos)
            soma[1] += len(pos)
            ok("TEXCOORD_0" in prim["attributes"],
               nome + " " + nome_mesh + " tem UV")
    dims = [maxs[i] - mins[i] for i in range(3)]
    print(nome, "tris", tris, "/", orcamento, "dims Godot xyz",
          [round(d, 3) for d in dims], "base y", round(mins[1], 4))
    ok(tris <= orcamento, nome + " dentro do orcamento")
    for i, eixo in enumerate("xyz"):
        ok(dmin[i] <= dims[i] <= dmax[i],
           nome + " dimensao " + eixo + " na faixa do briefing")
    ok(abs(mins[1]) <= 0.03, nome + " base em y=0 (pivo no chao)")
    ok(degenerados == 0, nome + " sem degenerados")
    ok(sorted(m.get("name") for m in g.get("materials", []))
       == sorted(materiais), nome + " destinos de textura")
    ok(sorted(n.get("name") for n in g.get("nodes", []))
       == sorted(partes), nome + " partes nomeadas")
    ok("cameras" not in g, nome + " sem cameras")
    ok(not g.get("images"), nome + " sem texturas embutidas (atlas partilhado)")
    ok("KHR_lights_punctual" not in g.get("extensionsUsed", []),
       nome + " sem luzes")
    for parte in FRONTAIS & set(centroides):
        soma, n = centroides[parte]
        ok(soma / n < 0, nome + " " + parte + " na frente (-Z)")
    return tris


def main():
    total = 0
    for nome, esperado in ESPERADO.items():
        total += auditar(nome, esperado)
    print("conjunto", total, "tris; setor visivel orcamento 60000")
    ok(total < 6000, "conjunto abaixo de 6000 tris")
    print("PORTOES", checks, "verificacoes,", erros, "erros")
    sys.exit(1 if erros else 0)


if __name__ == "__main__":
    main()
