#!/usr/bin/env python3
"""PAPIERS PEINTS + FENÊTRES de la maison achetée (planches Gemini « papier peints.jpg » et « fenetre et murs de coté.jpg »).
À lancer APRÈS traiter_hd.py. Sorties dans Assets/HD/ (images 3 fois plus grandes que le jeu) :
  v_papier_<n>.png       mur du haut, 23 cases de large sur 3 de haut (papier peint sur 2 rangées + lambris sur 1 rangée)
  v_papier_cote_<n>.png  mur de côté vu en biais (1 case de large, 7 de haut) : même papier, tourné et écrasé (la perspective)
  v_papier_icone_<n>.png petit échantillon pour le catalogue
  v_fenetre_<nom>.png    les fenêtres (fond de mur effacé), accrochables au mur
Le LAMBRIS est dessiné en pixels à la bonne échelle (les moulures de la planche seraient trop fines), avec les couleurs de la planche.
Les motifs (rayures, fleurs, losanges, étoiles) sont rendus à une échelle choisie (ECHELLES) pour rester lisibles."""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIG = os.path.join(RACINE, "Assets/Gemini/originaux")
SORTIE = os.path.join(RACINE, "Assets/HD")
F = 3                       # facteur HD
LARGEUR = 23 * 16 * F       # mur du haut : 23 cases
HAUT_PAPIER = 32 * F        # 2 rangées
HAUT_LAMBRIS = 16 * F       # 1 rangée

NOMS = ["Crème", "Bleu ciel", "Vert sauge", "Rose poudré", "Rayures", "Petites roses", "Losanges", "Étoiles"]
COLONNES = [(47, 377), (381, 720), (724, 1063), (1067, 1406), (1410, 1748), (1752, 2091), (2095, 2434), (2438, 2768)]
ECHELLES = {4: 0.55, 5: 0.40, 6: 0.55, 7: 0.40}   # styles à motif : échelle de réduction du motif (orig -> HD)


def teinte(c, k):
    return tuple(int(max(0, min(255, v * k))) for v in c)


def lambris(c_champ, c_clair, c_ombre):
    """Une tuile de lambris de 16x16 pixels du jeu (rangée du bas du mur) : moulure, panneau en creux, plinthe."""
    t = np.zeros((16, 16, 3), dtype=np.uint8)
    champ = np.array(c_champ); clair = np.array(c_clair); ombre = np.array(c_ombre)
    t[:] = champ
    t[0] = clair                      # dessus de la moulure
    t[1] = teinte(c_champ, 1.03)
    t[2] = ombre                      # ombre sous la moulure
    # panneau en creux : bord haut/gauche sombre, bas/droite clair
    for x in range(2, 14):
        t[4, x] = ombre
        t[12, x] = clair
    for y in range(4, 13):
        t[y, 2] = ombre
        t[y, 13] = clair
    t[5:12, 3:13] = teinte(c_champ, 1.025)
    t[13] = teinte(c_champ, 0.93)     # ombre sous le panneau
    t[14] = clair                     # plinthe
    t[15] = teinte(c_champ, 0.88)
    return Image.fromarray(t, "RGB").resize((16 * F, 16 * F), Image.NEAREST)


def periode(r):
    """Période horizontale d'un motif régulier (en pixels de la planche), ou None si le motif n'est pas régulier."""
    h, w, _ = r.shape
    meilleur, perr = None, 1e9
    for p in range(20, w // 2):
        err = np.abs(r[:, : w - p] - r[:, p:]).mean()
        if err < perr:
            meilleur, perr = p, err
    return (meilleur, perr)


def papier(i, a):
    x0, x1 = COLONNES[i]
    if i not in ECHELLES:   # unis : on garde le léger dégradé vertical de la planche
        profil = a[120:980, x0 + 40:x1 - 40].mean(axis=1)           # (hauteur, 3)
        profil = ndi.gaussian_filter1d(profil, 6, axis=0)
        idx = np.linspace(0, len(profil) - 1, HAUT_PAPIER).astype(int)
        col = profil[idx]
        return Image.fromarray(np.repeat(col[:, None, :], LARGEUR, axis=1).clip(0, 255).astype(np.uint8), "RGB")
    s = ECHELLES[i]
    hauteur = int(HAUT_PAPIER / s)
    y0 = 300
    r = a[y0:y0 + hauteur, x0 + 14:x1 - 14]
    p, err = periode(r)
    if err < 18.0:     # motif régulier : on découpe exactement une période
        tuile = r[:, :p]
    else:             # motif libre : fondu de raccord (la tuile se répète sans couture)
        w = r.shape[1]
        f = 50
        tuile = r[:, : w - f].copy()
        k = np.linspace(0, 1, f)[None, :, None]
        tuile[:, :f] = r[:, w - f:] * (1 - k) + r[:, :f] * k
    im = Image.fromarray(tuile.clip(0, 255).astype(np.uint8), "RGB")
    nw = max(8, round(im.size[0] * s))
    im = im.resize((nw, HAUT_PAPIER), Image.LANCZOS)
    n = LARGEUR // nw + 2
    grand = Image.new("RGB", (nw * n, HAUT_PAPIER))
    for k in range(n):
        grand.paste(im, (k * nw, 0))
    return grand.crop((0, 0, LARGEUR, HAUT_PAPIER))


def mur(i, a):
    x0, x1 = COLONNES[i]
    champ = a[1090:1130, x0 + 8:x0 + 40].reshape(-1, 3).mean(0)
    clair = a[1027:1031, x0 + 8:x0 + 40].reshape(-1, 3).mean(0)
    ombre = a[1038:1043, x0 + 8:x0 + 40].reshape(-1, 3).mean(0)
    haut = papier(i, a)
    bas = Image.new("RGB", (LARGEUR, HAUT_LAMBRIS))
    t = lambris(tuple(champ), tuple(clair), tuple(ombre))
    for x in range(0, LARGEUR, t.size[0]):
        bas.paste(t, (x, 0))
    m = Image.new("RGB", (LARGEUR, HAUT_PAPIER + HAUT_LAMBRIS))
    m.paste(haut, (0, 0)); m.paste(bas, (0, HAUT_PAPIER))
    arr = np.array(m).astype(float)
    # un peu d'ombre sous le plafond (les 5 premiers pixels du jeu)
    dg = np.clip(1.0 - np.linspace(0.18, 0, 5 * F), 0, 1)
    arr[: 5 * F] *= dg[:, None, None]
    m = Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGB")
    # pixels « du jeu » nets : on repasse par la taille du jeu puis on regrossit (aspect cohérent avec le reste)
    return m


def cote(m):
    """Mur de côté : 1 case de large (48 HD), 7 de haut (336 HD). Le mur du haut tourné d'un quart de tour (le haut du mur à l'extérieur,
    le lambris vers la pièce) et écrasé en largeur ; sombre (il reçoit moins de lumière)."""
    longueur = 7 * 16 * F
    morceau = m.crop((100, 0, 100 + longueur, m.size[1]))
    tourne = morceau.rotate(90, expand=True)                     # le haut du mur passe à gauche
    tourne = tourne.resize((16 * F, longueur), Image.LANCZOS)
    arr = np.array(tourne).astype(float) * 0.80
    degrade = np.linspace(0.92, 1.0, 16 * F)[None, :, None]      # un peu plus sombre vers le coin du plafond
    arr = arr * degrade
    return Image.fromarray(arr.clip(0, 255).astype(np.uint8), "RGB")


def fenetres():
    im = Image.open(os.path.join(ORIG, "fenetre et murs de coté.jpg")).convert("RGB")
    K = 1.408
    boites = {"nue": ((60, 130, 320, 430), 25), "rideaux_rouges": ((370, 120, 660, 495), 28), "rideaux_creme": ((700, 120, 985, 495), 28),
              "volets": ((1022, 140, 1310, 445), 26), "ronde": ((1345, 135, 1555, 320), 18), "baie": ((1590, 115, 1960, 515), 28)}
    for nom, ((x0, y0, x1, y1), h_jeu) in boites.items():
        c = np.array(im.crop((int(x0 * K), int(y0 * K), int(x1 * K), int(y1 * K)))).astype(float)
        ref = np.median(np.concatenate([c[:6, :6].reshape(-1, 3), c[:6, -6:].reshape(-1, 3)]), axis=0)
        cand = np.abs(c - ref).sum(axis=2) < 28
        lab, n = ndi.label(cand)
        bord = set(lab[0, :]) | set(lab[-1, :]) | set(lab[:, 0]) | set(lab[:, -1])
        bord.discard(0)
        al = ndi.binary_opening(~np.isin(lab, list(bord)), iterations=2)
        al = ndi.gaussian_filter(al.astype(float), 0.7)
        img = Image.fromarray(np.dstack([c, al * 255]).clip(0, 255).astype(np.uint8), "RGBA")
        img = img.crop(img.getbbox())
        k = (h_jeu * F) / img.size[1]
        img = img.resize((round(img.size[0] * k), h_jeu * F), Image.LANCZOS)
        img.save(os.path.join(SORTIE, f"v_fenetre_{nom}.png"))
        print("fenêtre", nom, "jeu", round(img.size[0] / F, 1), "x", h_jeu)


def main():
    a = np.array(Image.open(os.path.join(ORIG, "papier peints.jpg")).convert("RGB")).astype(float)
    os.makedirs(SORTIE, exist_ok=True)
    apercu = Image.new("RGB", (LARGEUR, (HAUT_PAPIER + HAUT_LAMBRIS) * 8 // 2), (20, 20, 20))
    for i in range(8):
        m = mur(i, a)
        m.save(os.path.join(SORTIE, f"v_papier_{i}.png"))
        cote(m).save(os.path.join(SORTIE, f"v_papier_cote_{i}.png"))
        m.crop((200, 20, 200 + 16 * F * 2, 20 + 16 * F * 2)).resize((16 * F * 2, 16 * F * 2)).save(os.path.join(SORTIE, f"v_papier_icone_{i}.png"))
        apercu.paste(m.crop((0, 0, LARGEUR // 2, m.size[1])), ((i % 2) * (LARGEUR // 2), (i // 2) * m.size[1]))
        print("papier", i, NOMS[i])
    apercu.save(os.path.join(RACINE, "Outils/apercus/papiers.png"))
    fenetres()


if __name__ == "__main__":
    main()
