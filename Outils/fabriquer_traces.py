"""Traces de pattes de chien (indice de quête), 10x8 px de jeu x3 sans lissage -> Assets/HD/v_traces.png"""
from PIL import Image
N = ["..........",
     ".d..d.....",
     "..........",
     "...dd..d..",
     "..dddd....",
     "..dddd.d..",
     "...dd.....",
     ".........."]
im = Image.new("RGBA", (10, 8), (0, 0, 0, 0))
for y, r in enumerate(N):
    for x, c in enumerate(r):
        if c == 'd': im.putpixel((x, y), (92, 62, 40, 235))
im.resize((30, 24), Image.NEAREST).save("Assets/HD/v_traces.png")
