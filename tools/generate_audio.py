#!/usr/bin/env python3
"""Genera todos los efectos de sonido y la música del juego por síntesis (sin samples de terceros).

Uso (desde la raíz del proyecto):  python3 tools/generate_audio.py
Necesita numpy y ffmpeg (para pasar la música a OGG). Escribe en assets/audio/.
"""
import os
import subprocess
import wave

import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(7)


# --- Piezas básicas -----------------------------------------------------------

def t(dur):
    return np.arange(int(SR * dur)) / SR


def osc(freq, dur, wave_name="sine"):
    """Oscilador; `freq` puede ser un número o un array (barridos)."""
    n = int(SR * dur)
    f = np.full(n, freq, dtype=float) if np.isscalar(freq) else np.resize(np.asarray(freq, dtype=float), n)
    phase = 2 * np.pi * np.cumsum(f) / SR
    if wave_name == "sine":
        return np.sin(phase)
    if wave_name == "tri":
        return 2 / np.pi * np.arcsin(np.sin(phase))
    if wave_name == "square":
        return np.tanh(4 * np.sin(phase))
    if wave_name == "saw":
        out = np.zeros(n)
        for k in range(1, 10):
            out += np.sin(k * phase) / k * (-1) ** (k + 1)
        return out * 0.6
    raise ValueError(wave_name)


def sweep(f0, f1, dur, curve=1.0):
    x = np.linspace(0, 1, int(SR * dur)) ** curve
    return f0 * (f1 / f0) ** x


def noise(dur):
    return rng.uniform(-1, 1, int(SR * dur))


def band(x, lo=None, hi=None):
    """Filtro pasa banda suave en frecuencia (fase cero)."""
    spec = np.fft.rfft(x)
    freqs = np.fft.rfftfreq(len(x), 1 / SR)
    gain = np.ones_like(freqs)
    if lo:
        gain *= 1 / (1 + (lo / np.maximum(freqs, 1e-6)) ** 4)
    if hi:
        gain *= 1 / (1 + (freqs / hi) ** 4)
    return np.fft.irfft(spec * gain, len(x))


def decay(n_or_sig, rate):
    n = n_or_sig if isinstance(n_or_sig, int) else len(n_or_sig)
    return np.exp(-np.arange(n) / SR * rate)


def adsr(n, a=0.01, d=0.05, s=0.7, r=0.05):
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    s_n = max(n - a_n - d_n - r_n, 0)
    env = np.concatenate([
        np.linspace(0, 1, max(a_n, 1)), np.linspace(1, s, max(d_n, 1)),
        np.full(s_n, s), np.linspace(s, 0, max(r_n, 1)),
    ])
    return np.resize(env, n) if len(env) >= n else np.pad(env, (0, n - len(env)))


def fade(x, a=0.003, r=0.01):
    x = x.copy()
    a_n, r_n = min(int(a * SR), len(x) // 2), min(int(r * SR), len(x) // 2)
    x[:a_n] *= np.linspace(0, 1, a_n)
    x[-r_n:] *= np.linspace(1, 0, r_n)
    return x


def place(parts, total):
    """Mezcla [(inicio_en_segundos, señal)] en un buffer de `total` segundos."""
    out = np.zeros(int(SR * total))
    for start, sig in parts:
        i = int(start * SR)
        sig = sig[: max(len(out) - i, 0)]
        out[i:i + len(sig)] += sig
    return out


def norm(x, peak=0.8):
    m = np.max(np.abs(x))
    return x if m == 0 else x * (peak / m)


def save_wav(name, x, peak=0.8):
    x = norm(fade(x), peak)
    path = os.path.join(OUT, "sfx", name + ".wav")
    with wave.open(path, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes((x * 32767).astype("<i2").tobytes())


# --- Efectos ------------------------------------------------------------------

def thump(f0=120, f1=60, dur=0.09, noise_hi=900, noise_amt=0.6):
    body = osc(sweep(f0, f1, dur), dur) * decay(int(SR * dur), 40)
    grit = band(noise(dur), 80, noise_hi) * decay(int(SR * dur), 70) * noise_amt
    return body + grit


def bell(freq, dur, rate=6.0):
    x = np.zeros(int(SR * dur))
    for mult, amp, r in [(1, 1.0, rate), (2.76, 0.35, rate * 1.8), (5.4, 0.18, rate * 2.6), (8.9, 0.08, rate * 3.5)]:
        x += osc(freq * mult, dur) * decay(len(x), r) * amp
    return x


def make_sfx():
    for i in range(4):
        save_wav(f"step{i + 1}", thump(105 + 12 * i, 55 + 5 * i, 0.08, 700 + 150 * i, 0.8), 0.55)
    save_wav("land", thump(140, 45, 0.16, 600, 0.9) , 0.75)
    whoosh = band(noise(0.22), 300, 2500) * np.sin(np.linspace(0, np.pi, int(SR * 0.22))) ** 2
    save_wav("jump", whoosh * 0.7 + osc(sweep(200, 480, 0.22), 0.22) * adsr(int(SR * 0.22), 0.02, 0.05, 0.5, 0.1) * 0.5, 0.5)
    save_wav("pickup", place([
        (0.0, band(noise(0.03), 1500, 6000) * decay(int(SR * 0.03), 150) * 0.6),
        (0.0, osc(620, 0.07, "tri") * decay(int(SR * 0.07), 30)),
        (0.06, osc(930, 0.1, "tri") * decay(int(SR * 0.1), 25)),
    ], 0.2), 0.6)
    save_wav("drop", place([
        (0.0, band(noise(0.08), 500, 2800) * decay(int(SR * 0.08), 60)),
        (0.0, osc(sweep(260, 150, 0.08), 0.08) * decay(int(SR * 0.08), 50) * 0.8),
        (0.09, band(noise(0.06), 700, 3200) * decay(int(SR * 0.06), 80) * 0.55),
        (0.15, band(noise(0.05), 900, 3500) * decay(int(SR * 0.05), 100) * 0.3),
    ], 0.25), 0.7)

    # Fregona: dos pasadas húmedas por bucle. La amplitud vuelve a cero en los extremos para que el bucle no haga clic.
    dur = 0.9
    strokes = np.abs(np.sin(2 * np.pi * t(dur) / dur)) ** 1.5
    save_wav("scrub_loop", band(noise(dur), 350, 2600) * strokes + band(noise(dur), 2500, 7000) * strokes * 0.25, 0.5)
    dur = 1.0
    strokes = np.abs(np.sin(2 * np.pi * t(dur) / dur)) ** 3
    squeak = osc(1900 + 500 * np.abs(np.sin(2 * np.pi * t(dur) / dur)) + 40 * np.sin(2 * np.pi * 31 * t(dur)), dur, "tri")
    save_wav("squeak_loop", squeak * strokes * 0.5 + band(noise(dur), 1500, 6000) * strokes * 0.35, 0.4)

    save_wav("plunge", place([
        (0.0, thump(190, 55, 0.14, 500, 0.5)),
        (0.13, osc(sweep(350, 950, 0.07), 0.07) * decay(int(SR * 0.07), 35) * 0.7),
        (0.13, band(noise(0.05), 800, 4000) * decay(int(SR * 0.05), 90) * 0.5),
    ], 0.3), 0.7)

    def bubbles(count, dur):
        parts = []
        for _ in range(count):
            f = rng.uniform(350, 1100)
            d = rng.uniform(0.03, 0.07)
            parts.append((rng.uniform(0, dur - 0.08), osc(sweep(f, f * 1.7, d), d) * np.hanning(int(SR * d)) * rng.uniform(0.2, 0.5)))
        return place(parts, dur)

    save_wav("splash", band(noise(0.5), 400, 6500) * decay(int(SR * 0.5), 9) + bubbles(9, 0.5), 0.7)
    save_wav("wet", band(noise(0.6), 250, 3000) * np.sin(np.linspace(0, np.pi, int(SR * 0.6))) ** 2 + bubbles(5, 0.6) * 0.7, 0.55)
    slurp = osc(sweep(280, 900, 0.32, 2.0), 0.32, "saw") * (0.6 + 0.4 * np.sin(2 * np.pi * 28 * t(0.32)))
    save_wav("dry", band(slurp, 200, 2500) * adsr(int(SR * 0.32), 0.03, 0.05, 0.8, 0.06) + band(noise(0.32), 800, 4000) * 0.2, 0.5)
    save_wav("unclog", place([
        (0.0, band(noise(0.9), 150, 1800) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * t(0.9))) * decay(int(SR * 0.9), 3)),
        (0.0, bubbles(14, 0.9)),
        (0.75, osc(sweep(420, 160, 0.18), 0.18) * np.hanning(int(SR * 0.18))),
    ], 1.0), 0.7)

    whistle = osc(sweep(1300, 320, 0.36) * (1 + 0.02 * np.sin(2 * np.pi * 9 * t(0.36))), 0.36) * adsr(int(SR * 0.36), 0.02, 0.05, 0.9, 0.05)
    save_wav("slip", place([(0.0, whistle * 0.7), (0.38, thump(150, 45, 0.2, 700, 1.0))], 0.62), 0.75)
    oof = band(osc(sweep(150, 85, 0.25), 0.25, "saw"), 100, 900) * adsr(int(SR * 0.25), 0.02, 0.05, 0.8, 0.1)
    save_wav("thief_slip", place([(0.0, whistle * 0.6), (0.38, thump(130, 40, 0.22, 600, 1.0)), (0.45, oof * 0.9)], 0.75), 0.75)
    save_wav("knock", place([
        (0.0, osc(sweep(420, 170, 0.16), 0.16, "tri") * decay(int(SR * 0.16), 22)),
        (0.0, band(noise(0.03), 1000, 5000) * decay(int(SR * 0.03), 120) * 0.6),
        (0.2, bell(1568, 0.25, 14) * 0.25), (0.3, bell(1760, 0.25, 14) * 0.25), (0.4, bell(1568, 0.3, 14) * 0.25),
    ], 0.75), 0.75)
    save_wav("flashlight", place([
        (0.0, band(noise(0.012), 2000, 9000) * decay(int(SR * 0.012), 400)),
        (0.0, osc(2400, 0.02) * decay(int(SR * 0.02), 250) * 0.5),
    ], 0.05), 0.4)
    gate = (np.sin(2 * np.pi * 9 * t(0.6)) > -0.2).astype(float) * (rng.uniform(0, 1, int(SR * 0.6)) > 0.03)
    save_wav("flicker", (band(osc(100, 0.6, "square"), 80, 3000) * 0.6 + band(noise(0.6), 3000, 9000) * 0.5) * gate * decay(int(SR * 0.6), 2.5), 0.5)
    beep = np.concatenate([band(osc(f, 0.11, "square"), 200, 3500) * adsr(int(SR * 0.11), 0.005, 0.01, 0.9, 0.02) for f in [880, 660] * 3])
    save_wav("alarm", beep, 0.5)
    save_wav("ching", place([(0.0, bell(2093, 0.5, 9)), (0.07, bell(2637, 0.6, 8)), (0.0, band(noise(0.12), 4000, 12000) * decay(int(SR * 0.12), 30) * 0.4)], 0.7), 0.5)
    save_wav("notice", place([(0.0, bell(880, 0.5, 9) * 0.8), (0.0, osc(1320, 0.4) * decay(int(SR * 0.4), 12) * 0.3)], 0.5), 0.4)
    save_wav("ui_click", osc(1050, 0.035, "tri") * decay(int(SR * 0.035), 90), 0.35)
    save_wav("task_done", place([(i * 0.08, bell(f, 0.45, 10)) for i, f in enumerate([1046.5, 1318.5, 1568.0, 2093.0])], 0.75), 0.5)
    save_wav("day_start", place([(0.0, bell(1318.5, 1.2, 4)), (0.45, bell(1046.5, 1.4, 3.5))], 1.9), 0.55)
    swell = np.linspace(0, 1, int(SR * 2.4)) ** 2
    sting = sum(band(osc(f, 2.4, "saw"), 40, 700) for f in [55.0, 65.4, 77.8]) * swell
    save_wav("night_start", sting + band(noise(2.4), 1500, 8000) * swell ** 3 * 0.35, 0.7)
    fanfare = [(0.0, 523.25, 0.12), (0.12, 659.25, 0.12), (0.24, 783.99, 0.12), (0.36, 1046.5, 0.9), (0.36, 783.99, 0.9), (0.36, 659.25, 0.9)]
    save_wav("win", place([(s, (osc(f, d, "tri") + band(osc(f, d, "saw"), 100, 3000) * 0.5) * adsr(int(SR * d), 0.01, 0.05, 0.8, 0.12)) for s, f, d in fanfare], 1.4), 0.6)
    sad = []
    for i, (f, d) in enumerate([(233.1, 0.36), (220.0, 0.36), (207.7, 0.36), (196.0, 1.1)]):
        vib = 1 + (0.03 * np.sin(2 * np.pi * 5.5 * t(d)) * np.linspace(0, 1, int(SR * d)) if i == 3 else 0)
        wah = band(osc(f * vib, d, "saw"), 120, 1400) * adsr(int(SR * d), 0.03, 0.1, 0.75, 0.12)
        sad.append((i * 0.4, wah))
    save_wav("lose", place(sad, 2.4), 0.6)
    save_wav("revive", place([(i * 0.07, bell(f, 0.6, 7) * (0.7 + 0.3 * np.sin(2 * np.pi * 12 * t(0.6)))) for i, f in enumerate([523.25, 659.25, 783.99, 1046.5, 1318.5, 1568.0])], 1.1), 0.5)
    woo = osc(sweep(620, 210, 1.1) * (1 + 0.04 * np.sin(2 * np.pi * 6 * t(1.1))), 1.1) * np.sin(np.linspace(0, np.pi, int(SR * 1.1)))
    save_wav("ghost", woo * 0.7 + band(noise(1.1), 600, 3000) * np.sin(np.linspace(0, np.pi, int(SR * 1.1))) * 0.2, 0.5)
    static = band(noise(0.1), 900, 3200)
    save_wav("walkie_on", place([(0.0, osc(1800, 0.015) * decay(int(SR * 0.015), 200)), (0.01, static * decay(len(static), 25))], 0.12), 0.4)
    save_wav("walkie_off", place([(0.0, static[: int(SR * 0.07)] * 0.8), (0.07, osc(1200, 0.02) * decay(int(SR * 0.02), 200))], 0.1), 0.4)
    save_wav("zip", osc(sweep(380, 1700, 0.16, 1.5), 0.16, "tri") * adsr(int(SR * 0.16), 0.01, 0.03, 0.8, 0.04), 0.4)


# --- Efectos de la semana, lo paranormal y el traidor (v0.6) ---------------------
# Van en su propia función y con su propio generador para no cambiar los sonidos de antes.

def make_sfx_v06():
    r = np.random.default_rng(606)

    def rnoise(dur):
        return r.uniform(-1, 1, int(SR * dur))

    # Megafonía: ding-dong de centro comercial y un poco de soplido de altavoz.
    chime = place([(0.0, bell(784.0, 0.9, 4.5)), (0.42, bell(622.3, 1.1, 4.0))], 1.6)
    hiss = band(rnoise(1.6), 1200, 5000) * 0.05
    save_wav("megaphone", band(chime, 250, 4500) + hiss, 0.55)

    # Maniquí: crujido de plástico y un arrastre corto.
    creak = band(osc(sweep(140, 95, 0.35) * (1 + 0.15 * np.sign(np.sin(2 * np.pi * 37 * t(0.35)))), 0.35, "saw"), 150, 2200)
    scrape = band(rnoise(0.3), 600, 3500) * np.sin(np.linspace(0, np.pi, int(SR * 0.3)))
    save_wav("mannequin", place([(0.0, creak * adsr(int(SR * 0.35), 0.01, 0.05, 0.8, 0.1)), (0.05, scrape * 0.5)], 0.45), 0.55)

    # Susto: golpe grave y chirrido que sube.
    shriek = band(osc(sweep(400, 1600, 0.5, 0.6), 0.5, "saw"), 300, 5000) * adsr(int(SR * 0.5), 0.005, 0.1, 0.6, 0.2)
    save_wav("scare", place([(0.0, thump(90, 35, 0.3, 500, 1.0)), (0.02, shriek * 0.6)], 0.6), 0.8)

    # Babas: chapoteo espeso y burbujas graves.
    glop = []
    for _ in range(6):
        f = r.uniform(120, 320)
        d = r.uniform(0.06, 0.12)
        glop.append((r.uniform(0, 0.4), osc(sweep(f, f * 2.2, d), d) * np.hanning(int(SR * d)) * r.uniform(0.4, 0.8)))
    save_wav("slime", band(rnoise(0.5), 100, 1200) * decay(int(SR * 0.5), 6) * 0.6 + place(glop, 0.5), 0.6)

    # Persiana metálica: traqueteo que baja y golpe al final.
    rattle = band(rnoise(1.0), 700, 5000) * (0.5 + 0.5 * (np.sin(2 * np.pi * 22 * t(1.0)) > 0))
    save_wav("shutter", place([(0.0, rattle * np.linspace(1, 0.7, int(SR * 1.0)) * 0.6), (0.95, thump(160, 60, 0.2, 1500, 1.0))], 1.2), 0.6)

    # Alguien forzando la persiana: dos golpes de chapa.
    bang = band(rnoise(0.25), 400, 4000) * decay(int(SR * 0.25), 16)
    save_wav("shutter_bang", place([(0.0, thump(190, 70, 0.18, 1800, 1.0)), (0.0, bang), (0.33, thump(170, 65, 0.2, 1500, 0.9)), (0.33, bang * 0.8)], 0.7), 0.75)

    # Ladrón atrapado: silbato de guarda, corto y largo.
    def whistle(dur):
        trill = 2300 * (1 + 0.035 * np.sign(np.sin(2 * np.pi * 28 * t(dur))))
        return (osc(trill, dur) + band(rnoise(dur), 2000, 5000) * 0.25) * adsr(int(SR * dur), 0.01, 0.03, 0.9, 0.05)
    save_wav("caught", place([(0.0, whistle(0.14)), (0.2, whistle(0.42))], 0.7), 0.5)

    # Timbre de colegio que suena solo a las tres: dos timbrazos y silencio, en bucle.
    ring = band(osc(1180, 1.1, "square") + osc(1490, 1.1, "square"), 600, 6000) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 17 * t(1.1)))) * adsr(int(SR * 1.1), 0.01, 0.05, 0.9, 0.25)
    save_wav("bell_loop", place([(0.0, ring), (1.5, ring * 0.8)], 5.0), 0.35)

    # Cuadro eléctrico: chasquido, zumbido que se apaga.
    hum = band(osc(sweep(100, 40, 0.8), 0.8, "square"), 60, 1500) * decay(int(SR * 0.8), 4)
    save_wav("breaker", place([(0.0, band(rnoise(0.02), 2000, 9000) * decay(int(SR * 0.02), 300)), (0.0, thump(300, 80, 0.08, 3000, 0.8)), (0.03, hum * 0.6)], 0.9), 0.6)

    # Denuncia: zumbador de concurso.
    save_wav("accuse", band(osc(196, 0.6, "square") + osc(201, 0.6, "square"), 100, 2500) * adsr(int(SR * 0.6), 0.005, 0.05, 0.9, 0.05), 0.55)

    # Traidor: acorde disonante bajito.
    tense = sum(band(osc(f, 1.6, "saw"), 60, 900) for f in [98.0, 103.8, 146.8]) * np.linspace(0, 1, int(SR * 1.6)) ** 0.5 * decay(int(SR * 1.6), 1.2)
    save_wav("traitor", tense, 0.6)

    # Cámaras: clic y estática.
    save_wav("camera", place([(0.0, osc(1500, 0.02) * decay(int(SR * 0.02), 250)), (0.01, band(rnoise(0.18), 1500, 7000) * decay(int(SR * 0.18), 18) * 0.6)], 0.2), 0.35)

    # Música de ascensor que suena sola: bossa lenta y desafinada, en bucle de 8 compases.
    beat = 0.5
    bars = 8
    dur = beat * 4 * bars
    x = np.zeros(int(SR * dur))
    chords = [[57, 60, 64, 67], [62, 65, 69, 72], [55, 59, 62, 65], [60, 64, 67, 71]]
    for bar in range(bars):
        notes = chords[bar % 4]
        start = bar * beat * 4
        for k, n in enumerate(notes):
            f = 440.0 * 2 ** ((n - 69) / 12) * (1 + 0.012 * np.sin(2 * np.pi * 0.3 * t(beat * 3.5)))
            tone = osc(f, beat * 3.5, "tri") * adsr(int(SR * beat * 3.5), 0.02, 0.3, 0.5, 0.4) * 0.18
            i0 = int(SR * (start + k * 0.03))
            x[i0:i0 + len(tone)] += tone[: len(x) - i0]
        for step in range(8):
            if step in (0, 3, 6):
                f = 440.0 * 2 ** ((notes[0] - 12 - 69) / 12)
                b = osc(f, beat * 0.9) * decay(int(SR * beat * 0.9), 5) * 0.35
                i0 = int(SR * (start + step * beat * 0.5))
                x[i0:i0 + len(b)] += b[: len(x) - i0]
    wobble = 1 + 0.25 * np.sin(2 * np.pi * 0.17 * t(dur))
    save_wav("elevator_loop", band(x * wobble, 120, 3200) + band(rnoise(dur), 2000, 6000) * 0.01, 0.45)


# --- Música ---------------------------------------------------------------------

def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


class Loop:
    """Buffer estéreo circular: lo que se sale por el final entra por el principio, así el bucle no tiene costura."""

    def __init__(self, seconds):
        self.n = int(SR * seconds)
        self.buf = np.zeros((self.n, 2))

    def add(self, start, sig, pan=0.0, gain=1.0):
        idx = (int(start * SR) + np.arange(len(sig))) % self.n
        left, right = np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4)
        np.add.at(self.buf[:, 0], idx, sig * gain * left)
        np.add.at(self.buf[:, 1], idx, sig * gain * right)

    def echo(self, delay, amount):
        d = int(delay * SR)
        wet = np.roll(self.buf[:, ::-1], d, axis=0) * amount + np.roll(self.buf, 2 * d, axis=0) * amount * 0.5
        self.buf += wet

    def save(self, name, peak=0.7):
        x = self.buf / np.max(np.abs(self.buf)) * peak
        wav = os.path.join(OUT, "music", name + ".wav")
        with wave.open(wav, "wb") as f:
            f.setnchannels(2)
            f.setsampwidth(2)
            f.setframerate(SR)
            f.writeframes((x * 32767).astype("<i2").tobytes())
        ogg = os.path.join(OUT, "music", name + ".ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", ogg], check=True)
        os.remove(wav)


def epiano(freq, dur):
    n = int(SR * dur)
    index = 2.2 * decay(n, 5)
    x = np.sin(2 * np.pi * freq * t(dur) + index * np.sin(2 * np.pi * freq * t(dur)))
    return x * decay(n, 2.2) * adsr(n, 0.005, 0.05, 0.9, 0.08)


def vibes(freq, dur):
    n = int(SR * dur)
    x = np.sin(2 * np.pi * freq * t(dur)) + 0.3 * np.sin(2 * np.pi * freq * 4 * t(dur)) * decay(n, 9)
    return x * decay(n, 2.5) * (0.8 + 0.2 * np.sin(2 * np.pi * 5 * t(dur))) * adsr(n, 0.004, 0.05, 0.9, 0.1)


def bass(freq, dur):
    n = int(SR * dur)
    return (np.sin(2 * np.pi * freq * t(dur)) + 0.35 * band(osc(freq, dur, "saw"), 30, 500)) * adsr(n, 0.008, 0.08, 0.7, 0.06)


def kick():
    return osc(sweep(120, 42, 0.16), 0.16) * decay(int(SR * 0.16), 18)


def shaker(amp):
    return band(noise(0.05), 5000, 14000) * decay(int(SR * 0.05), 70) * amp


def make_sfx_v08():
    """Sonidos de la 0.8.0. Con su propio generador de ruido, para no cambiar los demás."""
    own = np.random.default_rng(80)

    def hiss(dur):
        return own.uniform(-1, 1, int(SR * dur))

    # Puerta con llave: chirrido corto, golpe de madera y vuelta de cerradura.
    n = int(SR * 0.45)
    creak = band(osc(260 + 90 * np.sin(2 * np.pi * 5 * t(0.45)), 0.45, "saw"), 300, 2600) * np.hanning(n) * 0.25
    slam = osc(sweep(150, 60, 0.22), 0.22) * decay(int(SR * 0.22), 18) + band(hiss(0.22), 200, 1800) * decay(int(SR * 0.22), 30) * 0.7
    click = band(hiss(0.03), 1800, 8000) * decay(int(SR * 0.03), 160)
    save_wav("door", place([(0.0, creak), (0.42, slam), (0.72, click), (0.82, click * 0.8)], 1.0), 0.6)


def rim():
    return (osc(1750, 0.03) * 0.7 + band(noise(0.03), 1500, 6000) * 0.5) * decay(int(SR * 0.03), 130)


def snare():
    return (band(noise(0.14), 900, 7000) * 0.8 + osc(sweep(240, 170, 0.14), 0.14) * 0.5) * decay(int(SR * 0.14), 28)


CHORDS = {
    "Cmaj7": [48, 64, 67, 71], "Dm7": [50, 65, 69, 72], "G7": [43, 65, 71, 74], "Em7": [52, 67, 71, 74],
    "A7": [45, 67, 73, 76], "Fmaj7": [53, 64, 69, 72], "Am7": [45, 64, 67, 72], "Am": [45, 57, 60, 64],
    "Dm": [50, 57, 62, 65], "E7": [40, 56, 62, 68], "F": [41, 57, 60, 65],
}


def make_day():
    """Hilo musical de centro comercial: bossa suave en do mayor."""
    beat = 60 / 104
    bars = ["Cmaj7", "Cmaj7", "Dm7", "G7", "Em7", "A7", "Dm7", "G7"] * 2
    loop = Loop(len(bars) * 4 * beat)
    melody = {
        0: [(0, 76, 1), (1.5, 79, 1), (3, 76, 1)], 1: [(0.5, 74, 1), (2, 72, 2)],
        2: [(0, 77, 1), (1.5, 81, 1), (3, 77, 1)], 3: [(0.5, 74, 1.5), (2.5, 71, 1.5)],
        4: [(0, 79, 1), (1, 83, 1), (2, 79, 1), (3, 76, 1)], 5: [(0, 73, 2), (2.5, 76, 1)],
        6: [(0, 77, 1.5), (1.5, 74, 1), (3, 72, 1)], 7: [(0, 71, 2), (2.5, 74, 1)],
        8: [(0, 84, 1.5), (2, 79, 1), (3, 76, 1)], 9: [(0, 79, 3)],
        10: [(0, 81, 1), (1, 77, 1), (2, 74, 1), (3, 77, 1)], 11: [(0, 74, 2), (2, 77, 1.5)],
        12: [(0.5, 83, 1), (1.5, 79, 1), (2.5, 76, 1.5)], 13: [(0, 76, 1), (1, 73, 1), (2, 69, 2)],
        14: [(0, 72, 1), (1, 74, 1), (2, 77, 1), (3, 81, 1)], 15: [(0, 79, 1.5), (2, 74, 2)],
    }
    for b, name in enumerate(bars):
        start = b * 4 * beat
        notes = CHORDS[name]
        root = midi(notes[0] - 12)
        for hit, dur in [(0, 1.2), (1.5, 0.5), (3, 0.9)] if b % 2 == 0 else [(0.5, 0.9), (2, 0.5), (2.5, 1.2)]:
            for n in notes[1:]:
                loop.add(start + hit * beat, epiano(midi(n), dur * beat + 0.3), -0.25, 0.16)
        for hit, f, dur in [(0, root, 1.4), (1.5, root * 1.5, 0.5), (2, root * 1.5, 1.4), (3.5, root, 0.5)]:
            loop.add(start + hit * beat, bass(f, dur * beat), 0.0, 0.5)
        for eighth in range(8):
            loop.add(start + eighth * beat / 2, shaker(0.5 if eighth % 2 else 0.25), 0.4, 0.3)
        for hit in ([0, 1.5, 3] if b % 2 == 0 else [1, 2.5]):
            loop.add(start + hit * beat, rim(), -0.4, 0.35)
        for hit in [0, 2]:
            loop.add(start + hit * beat, kick(), 0.0, 0.45)
        for hit, n, dur in melody.get(b, []):
            loop.add(start + hit * beat, vibes(midi(n), dur * beat + 0.5), 0.2, 0.3)
    loop.echo(beat * 0.75, 0.16)
    loop.save("day")


def make_lobby():
    """Sala de espera: ritmo tranquilo en fa mayor."""
    beat = 60 / 88
    bars = ["Fmaj7", "Em7", "Dm7", "Cmaj7"] * 2
    loop = Loop(len(bars) * 4 * beat)
    melody = {
        0: [(0, 72, 1.5), (2, 76, 1), (3, 77, 1)], 1: [(0, 79, 2), (2.5, 76, 1.5)], 2: [(0, 77, 1), (1, 74, 1), (2, 72, 2)],
        3: [(0, 71, 1.5), (2, 67, 2)], 4: [(0, 81, 1.5), (2, 79, 1), (3, 77, 1)], 5: [(0, 76, 1), (1.5, 79, 2)],
        6: [(0, 77, 1), (1, 81, 1), (2, 77, 1), (3, 74, 1)], 7: [(0, 76, 3)],
    }
    for b, name in enumerate(bars):
        start = b * 4 * beat
        notes = CHORDS[name]
        for i, n in enumerate(notes[1:]):
            loop.add(start + i * 0.04, epiano(midi(n), 3.6 * beat), -0.2, 0.2)
        root = midi(notes[0] - 12)
        for hit, dur in [(0, 1.5), (2.5, 0.5), (3, 1)]:
            loop.add(start + hit * beat, bass(root, dur * beat), 0.0, 0.5)
        for hit in [0, 2.5]:
            loop.add(start + hit * beat, kick(), 0.0, 0.5)
        for hit in [1, 3]:
            loop.add(start + hit * beat, snare(), 0.1, 0.22)
        for eighth in range(8):
            loop.add(start + eighth * beat / 2, shaker(0.4 if eighth % 2 else 0.2), -0.4, 0.25)
        for hit, n, dur in melody.get(b, []):
            loop.add(start + hit * beat, vibes(midi(n), dur * beat + 0.6), 0.25, 0.26)
    loop.echo(beat * 0.75, 0.2)
    loop.save("lobby")


def make_night():
    """Turno de noche: colchón oscuro en la menor, campanitas sueltas y un theremin de serie B."""
    beat = 1.0
    bars = ["Am", "Am", "F", "F", "Dm", "Dm", "E7", "E7"]
    loop = Loop(len(bars) * 4 * beat)
    total = loop.n / SR
    for b, name in enumerate(bars):
        start = b * 4 * beat
        dur = 4 * beat + 1.5
        n = int(SR * dur)
        env = np.minimum(np.linspace(0, 1, n) * 3, 1) * np.minimum(np.linspace(1, 0, n) * 3, 1)
        for note in CHORDS[name]:
            f = midi(note)
            pad = band(osc(f * 0.997, dur, "saw") + osc(f * 1.004, dur, "saw"), 60, 650)
            loop.add(start, pad * env, rng.uniform(-0.5, 0.5), 0.1)
        loop.add(start, osc(midi(CHORDS[name][0] - 12), dur) * env * (0.8 + 0.2 * np.sin(2 * np.pi * 0.5 * t(dur))), 0.0, 0.3)
        # Latido.
        loop.add(start, kick(), 0.0, 0.35)
        loop.add(start + 0.3, kick() * 0.6, 0.0, 0.35)
    bells = [(1.5, 81), (3.0, 84), (6.5, 76), (9.0, 77), (10.5, 81), (14.0, 84), (17.5, 74), (19.0, 77), (22.5, 81), (25.0, 80), (27.5, 83), (30.0, 76)]
    for when, note in bells:
        loop.add(when, bell(midi(note), 2.5, 2.5), rng.uniform(-0.6, 0.6), 0.09)
    line = [(16.0, 69, 2), (18.0, 72, 2), (20.0, 74, 1.5), (21.5, 72, 2.5), (24.0, 71, 2), (26.0, 68, 2), (28.0, 71, 1.5), (29.5, 76, 2.5)]
    for when, note, dur in line:
        n = int(SR * dur)
        vib = 1 + 0.012 * np.sin(2 * np.pi * 5.5 * t(dur))
        loop.add(when, osc(midi(note + 12) * vib, dur) * adsr(n, 0.15, 0.1, 0.9, 0.3), 0.3, 0.07)
    wind = band(noise(total), 200, 1400) * (0.5 + 0.5 * np.sin(2 * np.pi * t(total) / total * 3)) ** 2
    loop.add(0, wind, 0.0, 0.05)
    loop.echo(0.75, 0.3)
    loop.save("night")


if __name__ == "__main__":
    os.makedirs(os.path.join(OUT, "sfx"), exist_ok=True)
    os.makedirs(os.path.join(OUT, "music"), exist_ok=True)
    import sys
    make_sfx_v08()
    if "--solo-nuevos" in sys.argv:
        raise SystemExit(0)
    make_sfx_v06()
    make_sfx()
    make_day()
    make_lobby()
    make_night()
    print("audio generado en", os.path.normpath(OUT))
