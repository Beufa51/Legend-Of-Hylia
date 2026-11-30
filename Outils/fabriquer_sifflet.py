"""Fabrique Assets/Sons/sifflet.wav : un coup de sifflet à roulette (le champ de Léon, fin du jeu). Python + numpy, aucune autre dépendance."""
import os
import wave
import numpy as np

TAUX = 22050
RACINE = os.path.join(os.path.dirname(__file__), "..")


def sifflet():
    duree = 0.85
    n = int(TAUX * duree)
    t = np.arange(n) / TAUX
    rng = np.random.default_rng(7)
    # note aiguë qui « roule » (la bille du sifflet) : vibrato rapide, montée très légère
    freq = 2750 + 90 * t + 170 * np.sin(2 * np.pi * 31 * t)
    phase = 2 * np.pi * np.cumsum(freq) / TAUX
    ton = np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase)
    souffle = rng.normal(0, 1, n)
    souffle = np.convolve(souffle, np.ones(6) / 6, mode="same")   # souffle un peu filtré
    son = ton * 0.75 + souffle * 0.18
    env = np.minimum(1.0, t / 0.018) * np.minimum(1.0, (duree - t) / 0.16)   # attaque courte, fin douce
    env *= 1.0 - 0.12 * np.sin(2 * np.pi * 9 * t) ** 2
    son *= env
    son = son / np.max(np.abs(son)) * 0.8
    return (son * 32767).astype(np.int16)


chemin = os.path.join(RACINE, "Assets", "Sons", "sifflet.wav")
with wave.open(chemin, "wb") as f:
    f.setnchannels(1)
    f.setsampwidth(2)
    f.setframerate(TAUX)
    f.writeframes(sifflet().tobytes())
print("écrit :", chemin)
