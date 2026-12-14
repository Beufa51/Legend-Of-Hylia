"""Image d'un bout de linge (chaussette blanche à rayure bleue) : indice de quête, 10x8 px de jeu x3 sans lissage -> Assets/HD/v_linge.png"""
from PIL import Image
N = ["..........",
     "..hhhhh...",
     "..bbbbb...",
     "..wwwww...",
     "..wwwww...",
     ".wwwwwww..",
     ".wwwwwwww.",
     "..ooooooo."]
C = {'h': (120, 160, 230), 'b': (70, 110, 200), 'w': (245, 245, 235), 'o': (60, 60, 80)}
im = Image.new("RGBA", (10, 8), (0, 0, 0, 0))
for y, r in enumerate(N):
    for x, c in enumerate(r):
        if c in C: im.putpixel((x, y), C[c] + (255,))
im.resize((30, 24), Image.NEAREST).save("Assets/HD/v_linge.png")
