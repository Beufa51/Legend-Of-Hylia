"""Découpe la planche Gemini des portraits (Assets/Gemini/originaux/portraits.jpg)
-> Assets/HD/portrait_<id>.png (52x52, affichés dans la boîte de dialogue).
Le héros (case 1) est volontairement ignoré : son visage de l'intro sera différent."""
from PIL import Image
import os
im = Image.open("Assets/Gemini/originaux/portraits.jpg").convert("RGB")
S = im.width / 2000
COLS = [63, 719, 1375]; LIGNES = [125, 813]; T = 562
# (rangée, colonne, id)
CASES = [(0, 1, "maman"), (0, 2, "capitaine"), (1, 0, "ermite"), (1, 1, "marchande"), (1, 2, "magicienne")]
os.makedirs("Assets/HD", exist_ok=True)

# 2e planche (cadres de bois autour de chaque portrait : on rogne le cadre).
# Ignorés : le soldat casqué (les gardes du jeu portent la capuche du héros) et la vieille villageoise (aucun personnage).
im2 = Image.open("Assets/Gemini/originaux/portraits2.jpg").convert("RGB")
S2 = im2.width / 2000
COLS2 = [135, 750, 1366]; LIGNES2 = [115, 715]; T2 = 502
for r, c, nom in [(0, 0, "valentine"), (1, 0, "colette"), (1, 1, "leon"), (1, 2, "anselme")]:
    x, y = int(COLS2[c] * S2) + 30, int(LIGNES2[r] * S2) + 30
    t = int(T2 * S2) - 60
    # le fond magenta devient un beige chaud (comme la 1re planche)
    p = im2.crop((x, y, x + t, y + t)).resize((52, 52), Image.BOX)
    px = p.load()
    for i in range(52):
        for j in range(52):
            R, G, B = px[i, j]
            if R > 110 and B > 90 and G < 0.62 * min(R, B):
                px[i, j] = (224, 160, 100)
    p.save(f"Assets/HD/portrait_{nom}.png")
    print(nom)

for r, c, nom in CASES:
    x, y = int(COLS[c] * S) + 6, int(LIGNES[r] * S) + 6
    t = int(T * S) - 12
    p = im.crop((x, y, x + t, y + t)).resize((52, 52), Image.BOX)
    p.save(f"Assets/HD/portrait_{nom}.png")
    print(nom)
