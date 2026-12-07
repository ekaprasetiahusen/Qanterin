"""
Qanterin - pembuat efek suara & musik orisinal (sintesis, 100% bebas royalti).

Dijalankan dengan Python bawaan Blender (Python 3), dari folder repo:
    blender -b --factory-startup -P tools/buat_audio.py

Hasil: game/assets/audio/*.wav (mono, 22050 Hz, 16-bit).
Semua bunyi dibuat dari gelombang sinus/segitiga/kotak dan noise,
jadi tidak ada sampel milik orang lain.
"""

import math
import os
import random
import struct
import wave

RATE = 22050
REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(REPO, "game", "assets", "audio")


# ------------------------------------------------------------------ dasar

def note(n):
    """Frekuensi dari nomor nada MIDI (60 = C4)."""
    return 440.0 * 2 ** ((n - 69) / 12.0)


def osc(kind, phase):
    p = phase % 1.0
    if kind == "sine":
        return math.sin(2 * math.pi * p)
    if kind == "tri":
        return 4 * abs(p - 0.5) - 1
    if kind == "square":
        return 1.0 if p < 0.5 else -1.0
    if kind == "saw":
        return 2 * p - 1
    raise ValueError(kind)


def env(t, dur, attack=0.005, release=0.05):
    if t < attack:
        return t / attack
    if t > dur - release:
        return max(0.0, (dur - t) / release)
    return 1.0


def tone(buf, start, dur, freq, kind="sine", vol=0.5, decay=0.0, slide=0.0, attack=0.005, release=0.05):
    """Tambahkan satu nada ke buffer (list float)."""
    i0 = int(start * RATE)
    n = int(dur * RATE)
    phase = 0.0
    for i in range(n):
        if i0 + i >= len(buf):
            break
        t = i / RATE
        f = freq * (1 + slide * t / dur)
        phase += f / RATE
        a = env(t, dur, attack, release) * vol
        if decay:
            a *= math.exp(-decay * t)
        buf[i0 + i] += osc(kind, phase) * a


def noise(buf, start, dur, vol=0.3, decay=20.0, lowpass=0.2, seed=1):
    rnd = random.Random(seed)
    i0 = int(start * RATE)
    y = 0.0
    for i in range(int(dur * RATE)):
        if i0 + i >= len(buf):
            break
        t = i / RATE
        y += lowpass * (rnd.uniform(-1, 1) - y)
        buf[i0 + i] += y * vol * math.exp(-decay * t) * env(t, dur, 0.001, 0.02)


def save(name, buf, peak=0.85):
    m = max(1e-9, max(abs(s) for s in buf))
    k = peak / m
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s * k)) * 32767)) for s in buf))
    print("[Qanterin] audio %s (%.2f detik)" % (os.path.basename(path), len(buf) / RATE))


def blank(seconds):
    return [0.0] * int(seconds * RATE)


# ------------------------------------------------------------------ efek suara

def sfx_klik():
    b = blank(0.06)
    tone(b, 0, 0.05, 1800, "sine", 0.6, decay=60)
    tone(b, 0, 0.03, 900, "tri", 0.3, decay=80)
    save("klik", b, 0.6)


def sfx_ding():
    b = blank(0.9)
    for start, n in ((0.0, 84), (0.14, 88)):
        f = note(n)
        tone(b, start, 0.7, f, "sine", 0.6, decay=6)
        tone(b, start, 0.5, f * 2.01, "sine", 0.2, decay=9)
        tone(b, start, 0.3, f * 3.0, "sine", 0.08, decay=14)
    save("ding", b, 0.75)


def sfx_ambil():
    b = blank(0.4)
    for k, n in enumerate((72, 76, 79)):
        tone(b, k * 0.07, 0.16, note(n), "square", 0.25, decay=10)
        tone(b, k * 0.07, 0.16, note(n), "sine", 0.4, decay=10)
    save("ambil", b, 0.7)


def sfx_sukses():
    b = blank(1.3)
    seq = (72, 76, 79, 84)
    for k, n in enumerate(seq):
        tone(b, k * 0.11, 0.2, note(n), "square", 0.2, decay=8)
        tone(b, k * 0.11, 0.2, note(n), "tri", 0.4, decay=8)
    for n in (72, 76, 79, 84):
        tone(b, 0.46, 0.8, note(n), "tri", 0.22, decay=3, release=0.3)
    save("sukses", b, 0.8)


def sfx_gagal():
    b = blank(0.9)
    for k, n in enumerate((67, 64, 60)):
        tone(b, k * 0.2, 0.3 if k < 2 else 0.55, note(n), "tri", 0.5, slide=-0.03 if k == 2 else 0.0, release=0.15)
    save("gagal", b, 0.7)


def sfx_tabrak():
    b = blank(0.45)
    noise(b, 0, 0.4, 0.8, decay=12, lowpass=0.15, seed=7)
    tone(b, 0, 0.3, 90, "sine", 0.9, decay=14, slide=-0.5)
    save("tabrak", b, 0.85)


def sfx_naik_level():
    b = blank(1.2)
    seq = (60, 64, 67, 72, 76, 79, 84)
    for k, n in enumerate(seq):
        tone(b, k * 0.06, 0.12, note(n), "square", 0.18, decay=12)
        tone(b, k * 0.06, 0.12, note(n), "sine", 0.35, decay=12)
    tone(b, 0.45, 0.7, note(84), "tri", 0.4, decay=4, release=0.3)
    tone(b, 0.45, 0.7, note(88), "tri", 0.3, decay=4, release=0.3)
    save("naik_level", b, 0.8)


def sfx_mesin():
    """Loop mesin 0,5 detik (40 putaran 80 Hz, menyambung mulus)."""
    b = blank(0.5)
    n = len(b)
    rnd = random.Random(3)
    y = 0.0
    for i in range(n):
        t = i / RATE
        base = 80.0
        s = 0.0
        for h, a in ((1, 1.0), (2, 0.5), (3, 0.35), (4, 0.2), (6, 0.1)):
            s += a * math.sin(2 * math.pi * base * h * t)
        # denyut silinder 20 Hz (10 putaran dalam 0,5 detik)
        s *= 0.75 + 0.25 * math.sin(2 * math.pi * 20 * t)
        y += 0.1 * (rnd.uniform(-1, 1) - y)
        b[i] = math.tanh(1.6 * s) + 0.15 * y
    save("mesin", b, 0.6)


# ------------------------------------------------------------------ musik

def musik():
    """Loop ceria 8 birama, 112 BPM, progresi C - G - Am - F."""
    bpm = 112.0
    beat = 60.0 / bpm
    bars = 8
    b = blank(bars * 4 * beat)
    chords = [(48, (60, 64, 67)), (43, (59, 62, 67)), (45, (60, 64, 69)), (41, (60, 65, 69))]
    penta = [72, 74, 76, 79, 81, 84]
    rnd = random.Random(2026)
    melody = []
    for bar in range(bars):
        for step in range(8):
            if step in (0, 3, 4, 6) or rnd.random() < 0.3:
                melody.append((bar, step, rnd.choice(penta)))
    for bar in range(bars):
        root, triad = chords[bar % 4]
        t0 = bar * 4 * beat
        # bas: ketukan 1 & 3, plus ketukan setengah
        for k, off in enumerate((0, 1.5, 2, 3.5)):
            n = root if k % 2 == 0 else root + 12
            tone(b, t0 + off * beat, beat * 0.45, note(n), "tri", 0.55, release=0.04)
        # akor "plak" di ketukan 2 & 4
        for off in (1, 3):
            for n in triad:
                tone(b, t0 + off * beat, beat * 0.35, note(n), "square", 0.06, decay=8)
                tone(b, t0 + off * beat, beat * 0.35, note(n), "sine", 0.12, decay=8)
        # drum: kick 1 & 3, snare 2 & 4, hihat tiap setengah ketukan
        for off in (0, 2):
            tone(b, t0 + off * beat, 0.18, 110, "sine", 0.7, decay=18, slide=-0.6)
        for off in (1, 3):
            noise(b, t0 + off * beat, 0.15, 0.35, decay=25, lowpass=0.6, seed=bar * 10 + off)
        for h in range(8):
            noise(b, t0 + h * beat / 2, 0.04, 0.12, decay=90, lowpass=0.95, seed=bar * 100 + h)
    for bar, step, n in melody:
        t = bar * 4 * beat + step * beat / 2
        tone(b, t, beat * 0.4, note(n), "square", 0.1, decay=5)
        tone(b, t, beat * 0.4, note(n), "tri", 0.22, decay=5)
    save("musik", b, 0.7)


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in (sfx_klik, sfx_ding, sfx_ambil, sfx_sukses, sfx_gagal, sfx_tabrak, sfx_naik_level, sfx_mesin, musik):
        f()


main()
