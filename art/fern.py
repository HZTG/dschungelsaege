"""Runde 216: Fern-Formen für die Häuser und Sachen im Camp (Handy). Schreibt models/fern.bin, fern.gd liest sie, netze.gd hängt sie als grobe Stufe an.
Neu machen, wenn sich ein Modell ändert (sonst nimmt das Spiel dafür einfach die genaue Form):
  godot --headless --path . -- --host --shot --mobile --handymess --fernliste      schreibt user://fern_ein.bin
  python art/fern.py fern_ein.bin models/fern.bin                                   braucht numpy, trimesh, embreex, zstandard
Was passiert: 1. Fasen und Rundungen weg (Kanten zusammenziehen, höchstens FEHLER daneben), 2. Winziges weg, 3. weg, was man von außen
nie sieht (Innenräume, Rückseiten, was in der Wand steckt)."""
import sys, json, struct, heapq, multiprocessing
import numpy as np

FEHLER, WINZIG = 0.045, 0.11  # in Metern. Ab wann die Form gilt, steht in fern.gd KANTE
PLATZ = 450e3    # ungepackt (geschätzt), macht etwa 270 KB: die App-Datei hat kaum Luft, die meisten gesparten Dreiecke je Byte zuerst
BUNT = 14        # mehr Farben auf einer Fläche: das Modell bleibt genau
LOHNT = 0.75      # höchstens so viel darf übrig bleiben, sonst lohnt keine eigene Form

def lesen(pfad):
    d = open(pfad, "rb").read(); p = 0
    while p < len(d):
        n = struct.unpack_from("<I", d, p)[0]; p += 4
        k = json.loads(d[p:p + n]); p += n
        fl = []
        for ecken, idx, netz, cull in k["flaechen"]:
            v = np.frombuffer(d, "<f4", ecken * 3, p).reshape(-1, 3).astype(float); p += ecken * 12
            nn = np.frombuffer(d, "<f4", ecken * 3, p).reshape(-1, 3).astype(float); p += ecken * 12
            g = np.frombuffer(d, "<f4", ecken * 3, p).reshape(-1, 3); p += ecken * 12
            i = np.frombuffer(d, "<i4", idx, p).reshape(-1, 3); p += idx * 4
            fl.append((v, nn, i, netz, int(cull), g))
        nutzen = min(k["mal"], 12) * max(0, min(1, (k["sicht"] - 20) / 60))  # was man nur aus der Nähe sieht, bekommt keine
        yield k["name"], nutzen, fl

def inseln(n, t):
    e = np.arange(n)
    def f(a):
        while e[a] != a:
            e[a] = e[e[a]]; a = e[a]
        return a
    for a, b, c in t:
        x, y, z = f(a), f(b), f(c); e[y] = x; e[f(z)] = x
    return np.array([f(a) for a in range(n)])

def ziehen(P, T, FEHLER):
    """Kanten zusammenziehen (Quadriken, Garland/Heckbert), Ecken landen dort, wo die drei Flächen sich treffen"""
    P = [p for p in P]; T = [list(t) for t in T]
    Q = [np.zeros((4, 4)) for _ in P]; W = [0.0] * len(P)
    an = [set() for _ in P]; kanten = {}
    for i, t in enumerate(T):
        a, b, c = (P[j] for j in t)
        n = np.cross(b - a, c - a); fl = np.linalg.norm(n)
        for j in t: an[j].add(i)
        for j in range(3):
            k = tuple(sorted((t[j], t[(j + 1) % 3]))); kanten.setdefault(k, []).append(i)
        if fl < 1e-12: continue
        n /= fl; q = np.append(n, -n @ a); q = np.outer(q, q) * fl
        for j in t: Q[j] = Q[j] + q; W[j] += fl
    for (a, b), l in kanten.items():
        if len(l) != 1: continue  # offener Rand: bleibt, wo er ist
        t = T[l[0]]; n = np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]]); d = P[b] - P[a]
        m = np.cross(n, d); fl = np.linalg.norm(m)
        if fl < 1e-12: continue
        m /= fl; q = np.append(m, -m @ P[a]); g = d @ d; q = np.outer(q, q) * g
        for j in (a, b): Q[j] = Q[j] + q; W[j] += g
    lebt = [True] * len(T); neu = [0] * len(P); weg = [False] * len(P)
    def kosten(a, b):
        q = Q[a] + Q[b]; w = max(W[a] + W[b], 1e-12)
        A, r = q[:3, :3], -q[:3, 3]
        wahl = [P[a], P[b], (P[a] + P[b]) / 2]
        ev = np.linalg.eigvalsh(A)
        if ev[0] > 1e-3 * ev[2]:
            x = np.linalg.solve(A, r)
            if np.linalg.norm(x - wahl[2]) < np.linalg.norm(P[a] - P[b]) * 1.5 + 0.02: wahl.insert(0, x)
        best = None
        for x in wahl:
            h = np.append(x, 1.0); e = max(0.0, h @ q @ h) / w
            if best is None or e < best[0] - 1e-12: best = (e, x)
        return best
    heap = []
    def rein(a, b):
        e, x = kosten(a, b)
        if e < FEHLER ** 2: heapq.heappush(heap, (e, min(a, b), max(a, b), neu[a] + neu[b], tuple(x)))
    for a, b in kanten: rein(a, b)
    while heap:
        e, a, b, st, x = heapq.heappop(heap)
        if weg[a] or weg[b] or st != neu[a] + neu[b]: continue
        x = np.array(x); ok = True
        for i in an[a] ^ an[b]:
            t = T[i]; v = [P[j] for j in t]; n0 = np.cross(v[1] - v[0], v[2] - v[0])
            v = [x if j in (a, b) else P[j] for j in t]; n1 = np.cross(v[1] - v[0], v[2] - v[0])
            l0, l1 = np.linalg.norm(n0), np.linalg.norm(n1)
            if l0 > 1e-9 and (l1 < 1e-9 or n0 @ n1 < 0.3 * l0 * l1): ok = False; break
        if not ok: continue
        P[a] = x; Q[a] = Q[a] + Q[b]; W[a] += W[b]; weg[b] = True; neu[a] += neu[b] + 1
        for i in list(an[b]):
            if a in T[i]:
                lebt[i] = False
                for j in T[i]: an[j].discard(i)
            else:
                T[i][T[i].index(b)] = a; an[a].add(i); an[b].discard(i)
        for j in {j for i in an[a] for j in T[i]} - {a}: neu_a = rein(a, j)
    return np.array(P), np.array([t for t, l in zip(T, lebt) if l], int).reshape(-1, 3)

def richtungen():
    r = []
    for h in (-0.05, 0.12, 0.35, 0.7, 1.2):
        n = 24 if h < 1 else 8
        for i in range(n):
            a = 2 * np.pi * (i + h * 3) / n; r.append((np.cos(a) * np.cos(h), np.sin(h), np.sin(a) * np.cos(h)))
    return np.array(r)

def sichtbar(V, F, ob, beide):
    """ob: diese Dreiecke verdecken (Glas nicht). beide: auch von hinten zu sehen"""
    import trimesh
    from trimesh.ray.ray_pyembree import RayMeshIntersector
    if not len(F): return np.zeros(0, bool)
    netz = RayMeshIntersector(trimesh.Trimesh(V, F[ob], process=False)) if ob.any() else None
    n = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); n = -n / np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]  # Godot: im Uhrzeigersinn ist vorn
    bary = np.array([(a, b, 1 - a - b) for a, b in ((1/3, 1/3), (.9, .05), (.05, .9), (.05, .05), (.48, .48), (.48, .04), (.04, .48), (.2, .2), (.6, .2), (.2, .6))])
    da = np.zeros(len(F), bool)
    for r in richtungen():
        for seite in (1, -1):
            wer = np.nonzero(~da & (n @ r * seite > 0.03) & (beide | (seite > 0)))[0]
            if not len(wer): continue
            if netz is None: da[wer] = True; continue
            o = np.einsum("bk,tkj->tbj", bary, V[F[wer]]).reshape(-1, 3) + np.repeat(n[wer], len(bary), 0) * seite * 0.004
            frei = ~netz.intersects_any(o, np.repeat(r[None], len(o), 0))
            da[wer] |= frei.reshape(len(wer), -1).any(1)
    return da

def modell(a):
    name, mal, fl = a
    return name, mal, sum(len(x[2]) for x in fl), stufe(fl, FEHLER, WINZIG)

def stufe(fl, fehler, winzig):
    teile = []  # [Fläche, Farbe, Dreiecke]: bunt bemalte Flächen (Zeltstreifen) je Farbe einzeln, sonst verlaufen die Farben
    for s, x in enumerate(fl):
        if not len(x[2]): continue
        g = np.round(x[5][x[2]].mean(1) / 0.1) * 0.1
        farben, welche = np.unique(g, axis=0, return_inverse=True); welche = welche.reshape(-1)
        if len(farben) > BUNT: return 0, None
        teile += [(s, [round(float(c), 2) for c in x[5][x[2][welche == k]].mean((0, 1))], x[2][welche == k]) for k in range(len(farben))]
    V, F, S, ab = [], [], [], 0
    for nr, (s, _, t) in enumerate(teile):
        v, _, _, netz, cull, _ = fl[s]
        u, inv = np.unique(np.round(v, 4), axis=0, return_inverse=True); inv = inv.reshape(-1); t2 = inv[t]
        t2 = t2[(t2[:, 0] != t2[:, 1]) & (t2[:, 1] != t2[:, 2]) & (t2[:, 0] != t2[:, 2])]
        t2 = t2[np.unique(np.sort(t2, 1), axis=0, return_index=True)[1]] if cull == 2 else t2
        ins = inseln(len(u), t2)
        for i in np.unique(ins[t2[:, 0]]) if len(t2) else []:
            tt = t2[ins[t2[:, 0]] == i]; wo, tt = np.unique(tt, return_inverse=True); tt = tt.reshape(-1, 3); p = u[wo]
            if (p.max(0) - p.min(0)).max() < winzig: continue
            p, tt = ziehen(p, tt, fehler)
            if not len(tt): continue
            V.append(p); F.append(tt + ab); S += [nr] * len(tt); ab += len(p)
    if not V: return 0, None
    V, F, S = np.vstack(V), np.vstack(F), np.array(S)
    da = sichtbar(V, F, np.array([fl[teile[s][0]][3] for s in S]), np.array([fl[teile[s][0]][4] != 0 for s in S]))
    F, S = F[da], S[da]
    aus = [[len(x[0]), []] for x in fl]
    for s, (flaeche, farbe, _) in enumerate(teile):  # Dreiecke einer Ebene hintereinander: fern.gd gibt ihnen gemeinsame Ecken
        f = F[S == s]; ecken, orte, idx = {}, [], []
        ins = inseln(len(V), f) if len(f) else None
        fn = np.cross(V[f[:, 1]] - V[f[:, 0]], V[f[:, 2]] - V[f[:, 0]]); fn = np.round(fn / np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None], 1) + 0.0
        for tri in sorted(range(len(f)), key=lambda k: (ins[f[k][0]], *fn[k])):
            t = list(f[tri]); k = t.index(min(t, key=lambda j: ecken.get(j, 1 << 30)))
            for j in t[k:] + t[:k]:
                if j not in ecken: ecken[j] = len(orte); orte.append([round(float(x) * 100) for x in V[j]])
                idx.append(ecken[j])
        if idx: aus[flaeche][1].append((farbe, [x for o in orte for x in o], idx))
    return len(F), aus

def auswahl(erg):
    platz, gut = PLATZ, {}
    gross = {n: sum(len(o) * 0.73 + len(i) * 0.9 + 20 for f in x[1] for _, o, i in f[1]) for n, x in erg.items()}
    for n in sorted(erg, key=lambda n: erg[n][0] / max(gross[n], 1), reverse=True):
        if erg[n][0] > 0 and gross[n] <= platz:
            platz -= gross[n]; gut[n] = erg[n]
    return gut

def schreiben(pfad, erg):
    """[Länge][Kopf als JSON][x][y][z][Dreiecke], alles als Unterschied zum Nachbarn (packt sich kleiner), das Ganze mit zstd. Liest fern.gd"""
    import zstandard
    kopf, spuren = {}, [[], [], [], []]
    for name in sorted(erg):
        kopf[name] = []
        for ecken, stuecke in erg[name][1]:
            kopf[name].append([ecken] + [[*farbe, len(orte) // 3, len(idx)] for farbe, orte, idx in stuecke])
            for _, orte, idx in stuecke:
                for k in range(3): spuren[k].append(np.diff(np.array(orte[k::3], int), prepend=0))
                i = np.array(idx, int)
                spuren[3].append(np.maximum.accumulate(np.concatenate([[-1], i]))[:-1] + 1 - i)
    k = json.dumps(kopf, separators=(",", ":")).encode()
    roh = struct.pack("<I", len(k)) + k
    for sp in spuren:
        b = np.concatenate(sp).astype("<i4").tobytes(); roh += struct.pack("<I", len(b)) + b
    open(pfad, "wb").write(struct.pack("<I", len(roh)) + zstandard.ZstdCompressor(level=22, write_content_size=True).compress(roh))
    print(len(kopf), "Modelle,", len(open(pfad, "rb").read()), "Bytes")

if __name__ == "__main__":
    alle = list(lesen(sys.argv[1])); nur = sys.argv[3:]
    if nur: alle = [a for a in alle if a[0] in nur]
    erg = {}
    with multiprocessing.Pool(3) as pool:
        for name, mal, alt, (neu, aus) in pool.imap_unordered(modell, alle, 1):
            if aus is not None and neu <= alt * LOHNT:
                erg[name] = ((alt - neu) * mal, aus)
            print("%-44s %6d -> %6d" % (name, alt, neu), flush=True)
    schreiben(sys.argv[2], auswahl(erg))
