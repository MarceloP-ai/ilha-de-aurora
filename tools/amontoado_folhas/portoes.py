"""Portoes automaticos do amontoado de folhas (ciclo novo).

Le os GLB exportados e falha se: triangulos > 300, LOD nao for
mais leve, dimensoes fora da faixa, base fora de y=0, materiais
ou partes faltando, luz/camera exportada, pivo fora da origem,
frente (galhos/frutinhas) fora de -Z, degenerados,
pecas flutuando (abas/almofadas/galhos/frutinhas sem contato).
Uso: python3 tools/amontoado_folhas/portoes.py
"""
import json
import os
import struct
import sys

BASE = os.path.dirname(os.path.abspath(__file__))
MODELOS = os.path.abspath(os.path.join(BASE, "..", "..", "modelos", "amontoados"))
checks = 0
erros = 0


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
    binario = resto[8:8 + bln]
    return g, binario


def accessor(g, binario, indice):
    acc = g["accessors"][indice]
    bv = g["bufferViews"][acc["bufferView"]]
    inicio = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    tipos = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    fmt = {5126: "f", 5123: "H", 5125: "I", 5121: "B"}[acc["componentType"]]
    n = tipos[acc["type"]]
    passo = bv.get("byteStride", struct.calcsize(fmt) * n)
    valores = []
    for i in range(acc["count"]):
        off = inicio + i * passo
        valores.append(struct.unpack_from("<" + fmt * n, binario, off))
    return valores


def componentes(pos, idx):
    """Componentes conexos soldando vertices por posicao.

    O exportador separa vertices por face (normal plana); sem
    soldar, cada triangulo pareceria uma peca solta.
    """
    solda = {}
    remap = []
    for p in pos:
        chave = tuple(round(c, 5) for c in p)
        remap.append(solda.setdefault(chave, len(solda)))
    pontos = [None] * len(solda)
    for p, i in zip(pos, remap):
        pontos[i] = p
    pai = list(range(len(pontos)))

    def raiz(a):
        while pai[a] != a:
            pai[a] = pai[pai[a]]
            a = pai[a]
        return a

    for t in range(0, len(idx), 3):
        a = remap[idx[t]]
        for j in idx[t + 1:t + 3]:
            ra, rb = raiz(a), raiz(remap[j])
            if ra != rb:
                pai[rb] = ra
    grupos = {}
    for i, p in enumerate(pontos):
        grupos.setdefault(raiz(i), []).append(p)
    return list(grupos.values())


def perfil_monte(q, altura):
    pontos = [(0.0, 0.80), (0.64, 0.72), (0.90, 0.38), (1.0, 0.0)]
    if q >= 1.0:
        return 0.0
    for (q0, z0), (q1, z1) in zip(pontos, pontos[1:]):
        if q <= q1:
            return altura * (z0 + (z1 - z0) * (q - q0) / (q1 - q0))
    return 0.0


def auditar(nome, meio=False):
    g, binario = ler_glb(os.path.join(MODELOS, nome))
    tris = 0
    degenerados = 0
    mins = [1e9] * 3
    maxs = [-1e9] * 3
    centroides = {}
    pecas = []
    base_ext = [0.0, 0.0]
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
            if nome_mesh == "BaseFolhas":
                base_ext[0] = max(base_ext[0],
                                  max(abs(p[0]) for p in pos))
                base_ext[1] = max(base_ext[1],
                                  max(abs(p[2]) for p in pos))
            else:
                for comp in componentes(pos, idx):
                    pecas.append((nome_mesh, comp))
            soma = centroides.setdefault(nome_mesh, [0.0, 0])
            soma[0] += sum(p[2] for p in pos)
            soma[1] += len(pos)
            ok("COLOR_0" in prim["attributes"],
               nome + " " + nome_mesh + " tem COLOR_0")
            ok("TEXCOORD_0" in prim["attributes"],
               nome + " " + nome_mesh + " tem UV")
    dims = [maxs[i] - mins[i] for i in range(3)]
    print(nome, "tris", tris, "dims Godot xyz",
          [round(d, 3) for d in dims], "base y", round(mins[1], 4))
    ok(tris <= 300, nome + " dentro do orcamento de 300 tris")
    if meio:
        ok(1.35 <= dims[0] <= 1.80, nome + " largura do meio")
        ok(1.10 <= dims[2] <= 1.60, nome + " profundidade do meio")
        ok(0.26 <= dims[1] <= 0.40, nome + " altura do meio ~0,32 m")
    else:
        ok(1.55 <= dims[0] <= 1.95, nome + " largura perto de 1,8 m")
        ok(1.25 <= dims[2] <= 1.65,
           nome + " profundidade perto de 1,5 m")
        ok(0.48 <= dims[1] <= 0.62, nome + " altura perto de 0,55 m")
    ok(abs(mins[1]) < 0.01, nome + " base em y=0 (pivo no chao)")
    ok(degenerados == 0, nome + " sem degenerados")
    nomes_mat = sorted(m.get("name") for m in g.get("materials", []))
    ok(nomes_mat == ["FolhasSecas", "FolhasVerdes", "Frutinha",
                     "Galho"], nome + " 4 materiais por destino")
    ok(len(g.get("images", [])) == 0, nome + " sem texturas embutidas (atlas partilhado)")
    ok("cameras" not in g, nome + " sem cameras")
    ok("KHR_lights_punctual" not in g.get("extensionsUsed", []),
       nome + " sem luzes")
    nos = g.get("nodes", [])
    ok(sorted(n.get("name") for n in nos) ==
       ["BaseFolhas", "CamadaSuperior", "Frutinhas", "Galhos"],
       nome + " 4 partes nomeadas")
    ok(all(not n.get("translation") and not n.get("rotation")
           and not n.get("scale") for n in nos),
       nome + " pivos na origem, transformacoes aplicadas")
    for parte in ("Galhos", "Frutinhas"):
        soma, n = centroides[parte]
        ok(soma / n < 0, nome + " " + parte + " na frente (-Z)")
    # Contato: nenhuma peca flutuando. Cada componente fora da
    # base toca o chao (y<=0,04) ou tem vertice enterrado no
    # perfil do monte; cada aba (5 vertices) encosta a ponta.
    rx_est = max(base_ext[0], dims[0] / 2 / 1.02)
    rz_est = max(base_ext[1], dims[2] / 2 / 1.02)
    altura_param = dims[1] / (1.32 if meio else 1.08)

    def ancorada(comp):
        if min(p[1] for p in comp) <= 0.04:
            return True
        for p in comp:
            q = ((p[0] / rx_est) ** 2 + (p[2] / rz_est) ** 2) ** 0.5
            if q <= 1.05 and p[1] <= perfil_monte(q, altura_param) + 0.02:
                return True
        return False

    for parte in ("CamadaSuperior", "Galhos", "Frutinhas"):
        comps = [c for n, c in pecas if n == parte]
        ok(bool(comps) and all(ancorada(c) for c in comps),
           nome + " " + parte + " sem pecas flutuando")
    abas = [c for n, c in pecas
            if n == "CamadaSuperior" and len(c) == 5]
    ok(len(abas) >= 6
       and max(min(p[1] for p in c) for c in abas) <= 0.04,
       nome + " pontas das abas no chao")
    return tris, dims


def main():
    for v in (1, 2, 3):
        perto, dims = auditar("amontoado_folhas_v%d.glb" % v)
        longe, _ = auditar("amontoado_folhas_v%d_lod.glb" % v)
        ok(longe < perto, "v%d LOD mais leve que perto" % v)
        meio, dims_meio = auditar(
            "amontoado_folhas_v%d_meio.glb" % v, meio=True)
        meio_lod, _ = auditar(
            "amontoado_folhas_v%d_meio_lod.glb" % v, meio=True)
        ok(meio_lod < meio, "v%d meio LOD mais leve" % v)
        ok(meio < perto, "v%d meio mais leve que inteiro" % v)
        ok(dims_meio[1] < dims[1] * 0.75,
           "v%d meio bem mais baixo que inteiro" % v)
    print("PORTOES", checks, "verificacoes,", erros, "erros")
    sys.exit(1 if erros else 0)


if __name__ == "__main__":
    main()
