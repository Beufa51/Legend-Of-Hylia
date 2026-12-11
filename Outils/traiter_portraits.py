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
for r, c, nom in CASES:
    x, y = int(COLS[c] * S) + 6, int(LIGNES[r] * S) + 6
    t = int(T * S) - 12
    p = im.crop((x, y, x + t, y + t)).resize((52, 52), Image.BOX)
    p.save(f"Assets/HD/portrait_{nom}.png")
    print(nom)
