"""Chien du village : Root_Walk/Root_Idle (cases 64 px, rangée 2 = profil vers la droite)
-> Assets/HD/animal_chien.png (6 images : marche x4, repos, renifle), pieds alignés en bas."""
from PIL import Image
ECH = 2.4
def cases(nom, r):
    im = Image.open(f"Assets/PNG/{nom}.png").convert("RGBA")
    return [im.crop((c*64, r*64, c*64+64, r*64+64)) for c in range(4)]
marche = cases("Root_Walk", 2); repos = cases("Root_Idle", 2)
imgs = marche + [repos[0], repos[2]]
boites = [i.getbbox() for i in imgs]
x0 = min(b[0] for b in boites); x1 = max(b[2] for b in boites)
y1 = max(b[3] for b in boites); y0 = min(b[1] for b in boites)
W = int((x1-x0)*ECH)+8; H = int((y1-y0)*ECH)+8
sheet = Image.new("RGBA", (W*6, H), (0,0,0,0))
for k, i in enumerate(imgs):
    c = i.crop((x0, y0, x1, y1)).resize((int((x1-x0)*ECH), int((y1-y0)*ECH)), Image.LANCZOS)
    sheet.alpha_composite(c, (k*W+4, 4))
sheet.save("Assets/HD/animal_chien.png"); print(sheet.size, (x1-x0, y1-y0))
