#!/usr/bin/env python3
"""Erzeugt die fünf Gong-Töne der App: python3 Tools/make_gong.py Meditation/Resources"""
import math
import os
import struct
import sys
import wave

SR = 44100


def ratios(f0, partials):
    return [(f0 * r, a, tau) for r, a, tau in partials]


# Name -> (Dauer in s, [(Frequenz in Hz, Lautstärke, Abklingzeit in s)]).
# Leicht verstimmte Paare erzeugen die typischen Schwebungen.
SOUNDS = {
    "schale": (7.0, ratios(196, [
        (1.000, 1.00, 5.0), (1.004, 0.55, 5.0), (2.710, 0.60, 3.2),
        (2.722, 0.30, 3.0), (5.150, 0.35, 1.8), (8.100, 0.15, 0.9)])),
    "schale_hoch": (6.0, ratios(330, [
        (1.000, 1.00, 4.0), (1.005, 0.50, 4.0), (2.710, 0.50, 2.4),
        (2.730, 0.25, 2.2), (5.150, 0.25, 1.2)])),
    "gong_tief": (8.0, ratios(110, [
        (1.000, 1.00, 6.0), (1.006, 0.60, 6.0), (1.480, 0.50, 4.5), (2.000, 0.45, 4.0),
        (2.370, 0.35, 3.0), (2.980, 0.30, 2.5), (3.600, 0.20, 1.8), (4.470, 0.15, 1.2),
        (5.300, 0.10, 0.8)])),
    "glocke": (6.0, ratios(523, [
        (0.500, 0.50, 5.0), (1.000, 1.00, 3.5), (1.190, 0.60, 2.5), (1.500, 0.35, 2.0),
        (2.000, 0.50, 1.8), (2.510, 0.25, 1.2), (3.010, 0.20, 0.9), (4.100, 0.10, 0.6)])),
    "zimbel": (6.0, [
        (2090, 1.00, 4.5), (2118, 0.90, 4.5), (5560, 0.30, 1.5), (5610, 0.25, 1.4),
        (9800, 0.08, 0.6)]),
}

out_dir = sys.argv[1] if len(sys.argv) > 1 else "."
for name, (dur, partials) in SOUNDS.items():
    samples = []
    for i in range(int(SR * dur)):
        t = i / SR
        v = sum(a * math.exp(-t / tau) * math.sin(2 * math.pi * f * t) for f, a, tau in partials)
        v *= min(1.0, t / 0.005)           # weicher Anschlag
        v *= min(1.0, (dur - t) / 0.8)     # Ausblenden
        samples.append(v)
    peak = max(abs(s) for s in samples)
    with wave.open(os.path.join(out_dir, f"gong_{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b"".join(struct.pack("<h", int(s / peak * 0.85 * 32767)) for s in samples))
