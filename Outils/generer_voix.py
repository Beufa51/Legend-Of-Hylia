#!/usr/bin/env python3
"""Génère les voix des dialogues avec ElevenLabs (clé injectée par le proxy de la session, ou ELEVENLABS_API_KEY).
Un fichier par ligne : Assets/Voix/<Nom>_<md5(ligne)[:10]>.mp3 (même nom que celui calculé par Scripts/dialogue.gd).
Ne régénère pas un fichier qui existe déjà (économise le quota). Usage : python3 Outils/generer_voix.py [Nom ...]"""
import hashlib, json, os, re, sys, urllib.request

RACINE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CLE = os.environ.get("ELEVENLABS_API_KEY", "dummy")
# Voix premade (disponibles sans abonnement). Matilda = chaleureuse, convient à Maman.
VOIX = {"Maman": "XrExE9yKIg1WjnnlVkGX"}
MODELE = "eleven_multilingual_v2"


def lignes_de(nom):
    """Toutes les lignes que dit `nom` dans generer_village.py (même découpage que le jeu)."""
    src = open(os.path.join(RACINE, "Outils", "generer_village.py"), encoding="utf-8").read()
    out = []
    for m in re.finditer(r'"[A-Za-z0-9]+ \d+ \d+ \w+!? \| ' + re.escape(nom) + r' \| (.*?)"', src):
        for version in m.group(1).split(" ## "):
            version = re.sub(r"^\[[^\]]*\]\s*", "", version)
            version = version.split(" >> ")[0].split(" | ")[0]
            for l in version.split(" // "):
                l = l.strip()
                if l and l not in out:
                    out.append(l)
    return out


def nom_fichier(nom, ligne):
    return "%s_%s.mp3" % (nom, hashlib.md5(ligne.encode("utf-8")).hexdigest()[:10])


def generer(nom, ligne):
    chemin = os.path.join(RACINE, "Assets", "Voix", nom_fichier(nom, ligne))
    if os.path.exists(chemin):
        return 0
    corps = json.dumps({"text": ligne, "model_id": MODELE,
                        "voice_settings": {"stability": 0.5, "similarity_boost": 0.75, "style": 0.3}}).encode()
    req = urllib.request.Request(
        "https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=mp3_44100_64" % VOIX[nom],
        data=corps, headers={"xi-api-key": CLE, "Content-Type": "application/json", "Accept": "audio/mpeg"})
    with urllib.request.urlopen(req, timeout=60) as r:
        open(chemin, "wb").write(r.read())
    return len(ligne)


if __name__ == "__main__":
    os.makedirs(os.path.join(RACINE, "Assets", "Voix"), exist_ok=True)
    total = 0
    for nom in (sys.argv[1:] or VOIX):
        for l in lignes_de(nom):
            total += generer(nom, l)
            print(nom, "|", l)
    print("caractères utilisés :", total)
