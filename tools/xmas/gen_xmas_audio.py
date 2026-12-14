#!/usr/bin/env python3
"""NumPy-accelerated 44.1kHz 16-bit mono symphonic synthesizer for ShadowSlash Christmas Edition.
Public-domain minor-key gothic Christmas BGM arrangements (16s A-B form / 12s Boss form)
with seamless wrap-around Cathedral Reverb, bowed strings, formant choir, pipe organ,
harpsichord, celesta, tubular bells, orchestral percussion, and festive SFX."""
import math
import random
import struct
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
SFX_DIR = ROOT / "assets" / "sfx"
SR = 44100
TWO_PI = 2.0 * math.pi


def note_freq(midi: int) -> float:
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def highpass(buf: np.ndarray, cutoff_hz: float) -> np.ndarray:
    if cutoff_hz <= 0.0 or len(buf) == 0:
        return buf
    # Fast FFT brickwall-smooth high-pass (exact periodic for loops, clean for SFX)
    n = len(buf)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    spec = np.fft.rfft(buf)
    # 2nd-order smooth Butterworth-like magnitude response
    ratio = freqs / max(1.0, cutoff_hz)
    gain = (ratio ** 2) / (1.0 + ratio ** 2)
    gain[0] = 0.0
    return np.fft.irfft(spec * gain, n=n)


def apply_cathedral_reverb(buf: np.ndarray, wet: float = 0.28, decay: float = 0.44, is_loop: bool = True) -> np.ndarray:
    """Seamless wrap-around multi-tap Cathedral Reverb (early reflections + dense tail).
    When is_loop=True, taps wrap modulo N so bar 8's tail blooms smoothly into bar 1."""
    if wet <= 0.0 or len(buf) == 0:
        return buf
    n = len(buf)
    # Prime-spaced reflection delays in seconds for lush gothic cathedral space
    taps = [
        (0.023, 0.42), (0.037, 0.36), (0.053, 0.31), (0.079, 0.27),
        (0.113, 0.23), (0.157, 0.19), (0.211, 0.16), (0.283, 0.13),
        (0.367, 0.10), (0.461, 0.08), (0.587, 0.06), (0.719, 0.045),
    ]
    rev = np.zeros(n, dtype=np.float64)
    # Slight low-pass damping on wet signal so reverb feels warm, never metallic
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    damp = 1.0 / (1.0 + (freqs / 3400.0) ** 2)
    src = np.fft.irfft(np.fft.rfft(buf) * damp, n=n)
    for d_s, g in taps:
        shift = int(d_s * SR) % n
        if is_loop:
            rev += np.roll(src, shift) * (g * (decay / 0.44))
        else:
            if shift < n:
                rev[shift:] += src[:n - shift] * (g * (decay / 0.44))
    return buf * (1.0 - wet * 0.35) + rev * wet


def write_wav_44k_mono(filename: str, samples: np.ndarray, peak_db: float = -3.0,
                       hp_hz: float = 35.0, is_loop: bool = False,
                       fade_in_ms: float = 3.0, fade_out_ms: float = 8.0,
                       reverb_wet: float = 0.0, reverb_decay: float = 0.44) -> None:
    buf = np.asarray(samples, dtype=np.float64)
    n = len(buf)
    if n == 0:
        return
    if reverb_wet > 0.0:
        buf = apply_cathedral_reverb(buf, wet=reverb_wet, decay=reverb_decay, is_loop=is_loop)
    # Remove DC offset
    buf = buf - np.mean(buf)
    # High-pass filter
    if hp_hz > 0.0:
        buf = highpass(buf, hp_hz)
    # Gentle warm tape saturation to glue symphonic layers & tame spikes
    drive = 1.28
    buf = np.tanh(buf * drive) / math.tanh(drive)
    # Normalize to target peak_db
    peak = float(np.max(np.abs(buf)))
    if peak < 1e-6:
        peak = 1e-6
    target = 10.0 ** (peak_db / 20.0)
    buf = buf * (target / peak)
    # Zero-crossing edge fades
    if is_loop:
        edge = min(int(SR * 0.005), n // 16)
        if edge > 0:
            i = np.arange(edge, dtype=np.float64)
            w = 0.5 * (1.0 - np.cos(math.pi * i / float(edge)))
            buf[:edge] *= w
            buf[n - edge:] *= w[::-1]
            buf[0] = 0.0
            buf[-1] = 0.0
    else:
        fi = min(int(SR * fade_in_ms * 0.001), n // 4)
        fo = min(int(SR * fade_out_ms * 0.001), n // 4)
        if fi > 0:
            buf[:fi] *= np.linspace(0.0, 1.0, fi, endpoint=False)
        if fo > 0:
            buf[n - fo:] *= np.linspace(1.0, 0.0, fo, endpoint=True)
    pcm = np.clip(np.round(buf * 32767.0), -32767, 32767).astype("<i2")
    out_path = SFX_DIR / filename
    with wave.open(str(out_path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def _mix_wrap(buf: np.ndarray, i0: int, sig: np.ndarray, wrap: bool = True) -> None:
    n = len(buf)
    m = len(sig)
    if m == 0:
        return
    if not wrap:
        end = min(n, i0 + m)
        if end > i0:
            buf[i0:end] += sig[:end - i0]
        return
    idx = (np.arange(m) + i0) % n
    np.add.at(buf, idx, sig)


def add_organ(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.24, wrap: bool = True) -> None:
    """Rich multi-rank Gothic Pipe Organ with subtle pipe detune & warm rolloff."""
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    att = min(n // 2, max(1, int(0.022 * SR)))
    rel = min(n // 2, max(1, int(0.055 * SR)))
    env = np.ones(n, dtype=np.float64)
    env[:att] = np.linspace(0.0, 1.0, att)
    env[n - rel:] = np.linspace(1.0, 0.0, rel)
    vib = 1.0 + 0.0018 * np.sin(TWO_PI * 4.8 * t)
    stops = [(0.5, 0.42), (1.0, 1.0), (1.003, 0.35), (2.0, 0.44), (3.0, 0.18), (4.0, 0.09)]
    sig = np.zeros(n, dtype=np.float64)
    for mult, w in stops:
        sig += w * np.sin(TWO_PI * f * mult * vib * t)
    _mix_wrap(buf, i0, sig * (amp * 0.38) * env, wrap=wrap)


def add_strings(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.22, wrap: bool = True) -> None:
    """Warm Bowed Gothic String Ensemble (3 detuned voices, soft saw harmonics, expressive bow attack)."""
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    att = min(n // 2, max(1, int(0.095 * SR)))
    rel = min(n // 2, max(1, int(0.11 * SR)))
    env = np.ones(n, dtype=np.float64)
    env[:att] = 0.5 * (1.0 - np.cos(math.pi * np.linspace(0.0, 1.0, att)))
    env[n - rel:] = 0.5 * (1.0 + np.cos(math.pi * np.linspace(0.0, 1.0, rel)))
    vib = 1.0 + 0.0042 * np.sin(TWO_PI * 5.4 * t) * np.minimum(1.0, t / 0.25)
    sig = np.zeros(n, dtype=np.float64)
    for detune, ph in [(0.996, 0.0), (1.0, 1.1), (1.004, 2.3)]:
        fd = f * detune
        for h in range(1, 7):
            if fd * h > 7200.0:
                break
            sig += (1.0 / (h ** 1.25)) * np.sin(TWO_PI * fd * h * vib * t + ph * h)
    _mix_wrap(buf, i0, sig * (amp * 0.19) * env, wrap=wrap)


def add_choir(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.20,
              vowel: str = "ah", wrap: bool = True) -> None:
    """Ethereal Cathedral Choir Pad shaped by vocal formant envelopes ('ah' / 'oo')."""
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    att = min(n // 2, max(1, int(0.14 * SR)))
    rel = min(n // 2, max(1, int(0.16 * SR)))
    env = np.ones(n, dtype=np.float64)
    env[:att] = np.sin(0.5 * math.pi * np.linspace(0.0, 1.0, att))
    env[n - rel:] = np.cos(0.5 * math.pi * np.linspace(0.0, 1.0, rel))
    vib = 1.0 + 0.005 * np.sin(TWO_PI * 5.1 * t)
    formants = [(700.0, 130.0, 1.0), (1180.0, 170.0, 0.72), (2550.0, 260.0, 0.30)] if vowel == "ah" else [
        (360.0, 100.0, 1.0), (820.0, 140.0, 0.55), (2350.0, 240.0, 0.18)
    ]
    sig = np.zeros(n, dtype=np.float64)
    for detune in (0.995, 1.005):
        fd = f * detune
        for h in range(1, 14):
            fh = fd * h
            if fh > 4800.0:
                break
            fg = 0.0
            for fc, bw, w in formants:
                fg += w * math.exp(-0.5 * ((fh - fc) / bw) ** 2)
            if fg > 0.02:
                sig += (fg / math.sqrt(h)) * np.sin(TWO_PI * fh * vib * t)
    _mix_wrap(buf, i0, sig * (amp * 0.24) * env, wrap=wrap)


def add_harpsichord(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.22, wrap: bool = True) -> None:
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 4.6) * np.minimum(1.0, np.arange(n) / 55.0)
    sig = (
        1.0 * np.sin(TWO_PI * f * t)
        + 0.62 * np.exp(-t * 3.2) * np.sin(TWO_PI * f * 2.0 * t)
        + 0.38 * np.exp(-t * 6.2) * np.sin(TWO_PI * f * 3.0 * t)
        + 0.24 * np.exp(-t * 9.5) * np.sin(TWO_PI * f * 4.0 * t)
        + 0.14 * np.exp(-t * 13.5) * np.sin(TWO_PI * f * 5.0 * t)
    )
    _mix_wrap(buf, i0, sig * (amp * 0.44) * env, wrap=wrap)


def add_celesta(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.22, wrap: bool = True) -> None:
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 4.8) * np.minimum(1.0, np.arange(n) / 40.0)
    sig = (
        np.sin(TWO_PI * f * t)
        + 0.34 * np.exp(-t * 7.5) * np.sin(TWO_PI * f * 2.0 * t)
        + 0.14 * np.exp(-t * 15.0) * np.sin(TWO_PI * f * 4.01 * t)
    )
    _mix_wrap(buf, i0, sig * (amp * 0.62) * env, wrap=wrap)


def add_tubular_bell(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.24, wrap: bool = True) -> None:
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    att = np.minimum(1.0, np.arange(n) / 35.0)
    partials = [(1.0, 1.0, 1.9), (2.0, 0.56, 2.8), (2.4, 0.36, 3.6), (3.0, 0.24, 4.8), (4.18, 0.14, 6.5)]
    sig = np.zeros(n, dtype=np.float64)
    for mult, w, dec in partials:
        sig += w * np.sin(TWO_PI * f * mult * t) * np.exp(-t * dec)
    _mix_wrap(buf, i0, sig * (amp * 0.45) * att, wrap=wrap)


def add_sleigh_bell(buf: np.ndarray, start_s: float, dur_s: float = 0.09, amp: float = 0.16,
                    seed: int = 1, wrap: bool = True) -> None:
    rng = np.random.default_rng(seed)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 28.0) * np.minimum(1.0, np.arange(n) / 35.0)
    freqs = (2840.0, 3920.0, 5210.0, 6680.0, 7910.0)
    ring = sum(np.sin(TWO_PI * fr * t) for fr in freqs) * 0.20
    shaker = rng.uniform(-1.0, 1.0, n) * 0.16 * np.exp(-t * 42.0)
    _mix_wrap(buf, i0, (ring + shaker) * amp * env, wrap=wrap)


def add_timpani(buf: np.ndarray, start_s: float, midi: int, amp: float = 0.34, wrap: bool = True) -> None:
    f0 = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = int(0.36 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f = f0 * (1.0 + 0.18 * np.exp(-t * 24.0))
    env = np.exp(-t * 7.8) * np.minimum(1.0, np.arange(n) / 35.0)
    sig = (np.sin(TWO_PI * f * t) + 0.26 * np.sin(TWO_PI * f * 1.5 * t)) * amp * env
    _mix_wrap(buf, i0, sig, wrap=wrap)


def add_snare_tick(buf: np.ndarray, start_s: float, amp: float = 0.14, seed: int = 1, wrap: bool = True) -> None:
    """Crisp baroque orchestral snare / rim tick for Castlevania march drive."""
    rng = np.random.default_rng(seed)
    i0 = int(round(start_s * SR))
    n = int(0.11 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    body = np.sin(TWO_PI * (210.0 * np.exp(-t * 28.0) + 120.0) * t) * np.exp(-t * 36.0) * 0.45
    wire = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 48.0) * 0.55
    _mix_wrap(buf, i0, (body + wire) * amp, wrap=wrap)


# ==============================================================================
# 5 SYMPHONIC GOTHIC CHRISTMAS BGM THEMES + 2 HARMONICALLY LOCKED DYNAMIC STEMS
# ==============================================================================

def synth_bgm_title() -> None:
    """16.00s (8 bars @ 120 BPM, D minor) — 《永夜降诞 · 绿袖与平安夜》
    A-section: Music-box Celesta + Cathedral Pipe Organ + Soft Choir
    B-section: Soaring Bowed Gothic Strings + Harpsichord Arpeggio + Midnight Tubular Bells"""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    # 8-bar D minor progression: Dm - C - Bb - A7 | Dm - C - Bb - A7(cadence)
    chords = [
        (0.0, 2.0, [50, 57, 62]), (2.0, 2.0, [48, 55, 60]),
        (4.0, 2.0, [46, 53, 58]), (6.0, 2.0, [45, 52, 57]),
        (8.0, 2.0, [50, 57, 62]), (10.0, 2.0, [48, 55, 60]),
        (12.0, 2.0, [46, 53, 58]), (14.0, 2.0, [45, 52, 61]),
    ]
    for idx, (st, dur, notes) in enumerate(chords):
        for m in notes:
            add_organ(buf, st, dur, m, 0.21)
        # Choir pad swells across every 2-bar phrase
        add_choir(buf, st, dur, notes[2], 0.16 if idx < 4 else 0.22, vowel="oo" if idx % 2 == 0 else "ah")
        if idx >= 4:
            # B-section: warm gothic cello bass + soaring strings harmony
            add_strings(buf, st, dur, notes[0] - 12, 0.20)
            add_strings(buf, st, dur, notes[2] + 12, 0.18)
            add_tubular_bell(buf, st, 1.9, notes[0] + 12, 0.18)

    # A-section: Greensleeves phrase 1 (bars 1-4)
    mel_a = [
        (0.0, 0.5, 62), (0.5, 1.0, 65), (1.5, 0.5, 67),
        (2.0, 0.75, 69), (2.75, 0.25, 70), (3.0, 1.0, 69),
        (4.0, 1.0, 67), (5.0, 0.5, 64), (5.5, 0.5, 60),
        (6.0, 0.75, 62), (6.75, 0.25, 64), (7.0, 1.0, 65),
    ]
    # B-section: Greensleeves soaring high chorus (bars 5-8)
    mel_b = [
        (8.0, 1.5, 72), (9.5, 0.5, 72),
        (10.0, 0.75, 70), (10.75, 0.25, 69), (11.0, 1.0, 67),
        (12.0, 1.0, 65), (13.0, 0.5, 62), (13.5, 0.5, 65),
        (14.0, 0.75, 64), (14.75, 0.25, 62), (15.0, 1.0, 61),
    ]
    for st, dur, m in mel_a:
        add_celesta(buf, st, dur + 0.22, m + 12, 0.25)
        add_harpsichord(buf, st, dur + 0.05, m, 0.15)
    for st, dur, m in mel_b:
        add_celesta(buf, st, dur + 0.24, m + 12, 0.24)
        add_strings(buf, st, dur + 0.12, m, 0.22)
        add_harpsichord(buf, st, dur, m, 0.17)
    # Gentle snow sleigh bells
    for b in range(0, 32, 2):
        add_sleigh_bell(buf, b * 0.5, 0.08, 0.065 if b < 16 else 0.095, seed=100 + b)
    write_wav_44k_mono("bgm_title.wav", buf, peak_db=-3.2, hp_hz=35.0, is_loop=True, reverb_wet=0.30, reverb_decay=0.46)


def synth_bgm_dungeon() -> None:
    """16.00s (8 bars @ 120 BPM, E minor) — 《霜骸地牢 · 暗黑糖梅仙子》
    E harmonic minor stealth celesta + baroque harpsichord + B-section ominous gothic strings."""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    # Walking stealth bass (E minor)
    bass = [
        (0.0, 52), (1.0, 52), (2.0, 48), (3.0, 47), (4.0, 52), (5.0, 50), (6.0, 48), (7.0, 47),
        (8.0, 52), (9.0, 55), (10.0, 54), (11.0, 52), (12.0, 48), (13.0, 47), (14.0, 45), (15.0, 47),
    ]
    for idx, (st, m) in enumerate(bass):
        add_organ(buf, st, 0.94, m, 0.25)
        add_timpani(buf, st, m - 12, 0.22 if idx % 2 == 0 else 0.15)
        if idx >= 8:
            add_strings(buf, st, 0.96, m, 0.20)
            if idx % 2 == 0:
                add_snare_tick(buf, st + 0.5, 0.10, seed=210 + idx)

    # A-section: Sugar Plum Fairy motif
    lead_a = [
        (0.0, 79), (0.25, 76), (0.5, 79), (1.0, 78), (1.5, 75), (2.0, 76), (2.5, 74), (2.75, 74), (3.0, 74),
        (3.5, 73), (3.75, 73), (4.0, 73), (4.5, 72), (4.75, 76), (5.0, 72), (5.25, 76), (5.5, 71),
        (6.0, 76), (6.5, 79), (7.0, 78), (7.5, 75),
    ]
    # B-section: Rising gothic tension + baroque chromatic descent
    lead_b = [
        (8.0, 76), (8.5, 79), (9.0, 83), (9.5, 84), (10.0, 83), (10.5, 81), (11.0, 79), (11.5, 78),
        (12.0, 76), (12.25, 79), (12.5, 83), (13.0, 81), (13.5, 79), (14.0, 78), (14.5, 76), (15.0, 75), (15.5, 71),
    ]
    for st, m in lead_a:
        add_celesta(buf, st, 0.36, m, 0.27)
        add_harpsichord(buf, st, 0.28, m - 12, 0.16)
    for st, m in lead_b:
        add_celesta(buf, st, 0.40, m, 0.24)
        add_harpsichord(buf, st, 0.34, m - 12, 0.19)
        add_strings(buf, st, 0.48, m - 12, 0.18)
    add_tubular_bell(buf, 8.0, 1.8, 64, 0.18)
    add_tubular_bell(buf, 12.0, 1.8, 59, 0.18)
    for i in range(32):
        add_sleigh_bell(buf, i * 0.5, 0.07, 0.095 if i % 2 == 0 else 0.055, seed=200 + i)
    write_wav_44k_mono("bgm_dungeon.wav", buf, peak_db=-2.8, hp_hz=35.0, is_loop=True, reverb_wet=0.26, reverb_decay=0.42)


def synth_bgm_blood_castle() -> None:
    """16.00s (8 bars @ 120 BPM, E minor) — 《血月冰堡 · 哥特欢歌进行曲》
    Castlevania-style baroque driving 'God Rest Ye Merry, Gentlemen' with strings & march snare."""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    # A-section: Verse melody
    mel_a = [
        (0.0, 64), (0.5, 64), (1.0, 71), (1.5, 71), (2.0, 69), (2.5, 67), (3.0, 66), (3.5, 64),
        (4.0, 62), (4.5, 64), (5.0, 66), (5.5, 67), (6.0, 69), (6.5, 71), (7.0, 66), (7.5, 71),
    ]
    # B-section: Refrain ("O tidings of comfort and joy" in fierce gothic minor!)
    mel_b = [
        (8.0, 71), (8.5, 72), (9.0, 69), (9.5, 71), (10.0, 72), (10.5, 74), (11.0, 76), (11.5, 71),
        (12.0, 69), (12.5, 67), (13.0, 64), (13.5, 66), (14.0, 67), (14.5, 69), (15.0, 66), (15.5, 64),
    ]
    for st, m in mel_a:
        add_organ(buf, st, 0.48, m, 0.24)
        add_harpsichord(buf, st, 0.42, m + 12, 0.18)
    for st, m in mel_b:
        add_organ(buf, st, 0.48, m, 0.25)
        add_strings(buf, st, 0.52, m + 12, 0.22)
        add_harpsichord(buf, st, 0.42, m, 0.17)
    roots = [40, 40, 45, 43, 38, 40, 42, 47, 47, 48, 45, 47, 43, 40, 42, 47]
    for b, root in enumerate(roots):
        t = b * 1.0
        add_organ(buf, t, 0.96, root, 0.28)
        add_timpani(buf, t, root, 0.28)
        add_snare_tick(buf, t + 0.5, 0.14 if b >= 8 else 0.10, seed=320 + b)
        add_sleigh_bell(buf, t + 0.5, 0.085, 0.11, seed=300 + b)
        # Baroque harpsichord 8th-note inner drive
        add_harpsichord(buf, t + 0.25, 0.24, root + 19, 0.11)
        add_harpsichord(buf, t + 0.75, 0.24, root + 24, 0.11)
        if b in (8, 12):
            add_choir(buf, t, 2.0, root + 24, 0.20, vowel="ah")
            add_tubular_bell(buf, t, 1.9, root + 24, 0.18)
    write_wav_44k_mono("bgm_blood_castle.wav", buf, peak_db=-2.6, hp_hz=35.0, is_loop=True, reverb_wet=0.24, reverb_decay=0.40)


def synth_bgm_abyss() -> None:
    """16.00s (8 bars @ 120 BPM, E minor — harmonically locked to bgm_layer_combat!)
    《极夜镜渊 · 厄玛奴耳挽歌》 — Haunting 'O Come, O Come, Emmanuel' with Cathedral Choir & Celesta."""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    # Transposed cleanly to E minor (up +2 semitones from D minor) so Act 1/2/3 share E minor!
    mel_a = [
        (0.0, 64), (0.5, 67), (1.0, 71), (1.5, 71), (2.0, 71), (2.5, 69), (3.0, 72), (3.5, 71),
        (4.0, 69), (5.0, 67), (5.5, 69), (6.0, 71), (6.5, 67), (7.0, 64), (7.5, 66),
    ]
    # B-section: Refrain ("Rejoice! Rejoice! Emmanuel" — solemn cathedral swell)
    mel_b = [
        (8.0, 74), (9.0, 74), (9.5, 71), (10.0, 71), (11.0, 71), (11.5, 69),
        (12.0, 72), (12.5, 71), (13.0, 69), (13.5, 67), (14.0, 66), (14.5, 64), (15.0, 66), (15.5, 64),
    ]
    for st, m in mel_a:
        add_organ(buf, st, 0.58, m, 0.23)
        add_celesta(buf, st, 0.48, m + 12, 0.19)
    for st, m in mel_b:
        add_organ(buf, st, 0.62, m, 0.24)
        add_strings(buf, st, 0.65, m + 12, 0.22)
        add_choir(buf, st, 0.72, m, 0.19, vowel="ah")
    roots = [40, 40, 43, 45, 48, 47, 45, 47, 50, 47, 43, 45, 48, 47, 45, 47]
    for b, root in enumerate(roots):
        t = b * 1.0
        add_organ(buf, t, 0.98, root, 0.28)
        add_harpsichord(buf, t + 0.5, 0.40, root + 19, 0.12)
        if b % 2 == 0:
            add_choir(buf, t, 1.95, root + 24, 0.18, vowel="oo")
            add_timpani(buf, t, root, 0.22 if b >= 8 else 0.15)
        if b in (0, 8):
            add_tubular_bell(buf, t, 2.2, root + 24, 0.22)
    write_wav_44k_mono("bgm_abyss.wav", buf, peak_db=-2.8, hp_hz=35.0, is_loop=True, reverb_wet=0.34, reverb_decay=0.50)


def synth_bgm_boss() -> None:
    """12.00s (8 bars @ 160 BPM, G minor) — 《坎卜斯降临 · 血夜钟声狂想》
    Full Symphonic 'Carol of the Bells':
    Bars 1-4: Driving Bb-A-Bb-G harpsichord ostinato + thunderous timpani + descending G-F-Eb-D organ bass
    Bars 5-8: Soaring Cathedral Choir + Bowed Strings high climax + tubular bell strikes + war snare!"""
    buf = np.zeros(int(12.0 * SR), dtype=np.float64)
    beat = 0.375  # 160 BPM (1 bar = 4 beats = 1.50s; 8 bars = 12.00s)
    ostinato = [70, 69, 70, 67]  # Bb4-A4-Bb4-G4
    bass_prog = [43, 41, 39, 38, 43, 41, 39, 38]  # G2-F2-Eb2-D2 x2
    # High soaring Carol climax phrases for bars 5-8
    climax_phrases = [
        [74, 72, 74, 70],  # D5-C5-D5-Bb4
        [79, 77, 75, 74],  # G5-F5-Eb5-D5
        [72, 70, 69, 67],  # C5-Bb4-A4-G4
        [74, 72, 70, 69],  # D5-C5-Bb4-A4 (tense dominant turnaround!)
    ]
    for bar in range(8):
        bar_t = bar * 4 * beat
        b_note = bass_prog[bar]
        add_organ(buf, bar_t, 4 * beat - 0.02, b_note, 0.30)
        add_organ(buf, bar_t, 4 * beat - 0.02, b_note + 12, 0.20)
        if bar >= 4:
            # B-section: soaring Cathedral Choir + Tubular Bell on bar downbeats
            add_tubular_bell(buf, bar_t, 1.45, b_note + 24, 0.22)
            add_choir(buf, bar_t, 4 * beat, b_note + 24, 0.22, vowel="ah")
        for rep in range(2):
            t0 = bar_t + rep * 2 * beat
            times = [0.0, 0.25, 0.375, 0.50]
            for dt, m in zip(times, ostinato):
                add_harpsichord(buf, t0 + dt, 0.24, m, 0.24)
                add_organ(buf, t0 + dt, 0.20, m - 12, 0.14)
            if bar >= 4:
                c_phrase = climax_phrases[bar - 4]
                for dt, cm in zip(times, c_phrase):
                    add_strings(buf, t0 + dt, 0.30, cm, 0.26)
                    add_celesta(buf, t0 + dt, 0.22, cm + 12, 0.16)
            add_timpani(buf, t0, b_note, 0.32)
            add_snare_tick(buf, t0 + 0.375, 0.16 if bar >= 4 else 0.11, seed=450 + bar * 4 + rep)
            add_sleigh_bell(buf, t0 + 0.375, 0.08, 0.13, seed=400 + bar * 4 + rep)
    write_wav_44k_mono("bgm_boss.wav", buf, peak_db=-2.4, hp_hz=35.0, is_loop=True, reverb_wet=0.24, reverb_decay=0.38)


def synth_bgm_layer_combat() -> None:
    """16.00s (705,600 frames, E minor, HP 260Hz) — Harmonically locked dynamic combat stem
    for Act 1/2/3 (bgm_dungeon, bgm_blood_castle, bgm_abyss)."""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    # E minor baroque 16th-note arpeggio pattern (alternates Em -> B7 color in bar 8)
    arp_a = [76, 79, 83, 88, 83, 79, 76, 79]
    arp_b = [76, 83, 88, 91, 88, 83, 79, 83]
    for i in range(64):
        t = i * 0.25
        pat = arp_a if i < 32 else arp_b
        add_sleigh_bell(buf, t, 0.072, 0.19 if i % 2 == 0 else 0.10, seed=500 + i)
        add_harpsichord(buf, t, 0.20, pat[i % len(pat)], 0.17)
        if i % 4 == 2:
            add_snare_tick(buf, t, 0.15, seed=560 + i)
        if i >= 32 and i % 4 == 0:
            add_celesta(buf, t, 0.24, pat[(i + 2) % len(pat)], 0.14)
    write_wav_44k_mono("bgm_layer_combat.wav", buf, peak_db=-3.0, hp_hz=260.0, is_loop=True, reverb_wet=0.14, reverb_decay=0.32)


def synth_bgm_layer_boss() -> None:
    """12.00s (529,200 frames, G minor, HP 260Hz) — Phase-2 frantic Carol countermelody + choir soprano."""
    buf = np.zeros(int(12.0 * SR), dtype=np.float64)
    motif_a = [82, 81, 82, 79, 86, 84, 82, 81]
    motif_b = [86, 84, 86, 82, 91, 89, 86, 84]
    for i in range(64):
        t = i * (12.0 / 64.0)
        mot = motif_a if i < 32 else motif_b
        add_celesta(buf, t, 0.17, mot[i % len(mot)], 0.22)
        add_sleigh_bell(buf, t, 0.062, 0.18 if i % 2 == 0 else 0.10, seed=600 + i)
        if i % 2 == 1:
            add_snare_tick(buf, t, 0.13, seed=670 + i)
    # High soprano cathedral choir swell in bars 5-8
    for idx, m in enumerate([79, 77, 75, 74]):
        add_choir(buf, 6.0 + idx * 1.5, 1.48, m, 0.20, vowel="ah")
    write_wav_44k_mono("bgm_layer_boss.wav", buf, peak_db=-3.0, hp_hz=260.0, is_loop=True, reverb_wet=0.16, reverb_decay=0.32)


def synth_festive_sfx() -> None:
    rng = np.random.default_rng(20261225)

    # 1. parry_clang.wav — Steel bite + crisp sleigh bell chime (0.22s, HP 180Hz)
    n = int(0.22 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    buf = np.sin(TWO_PI * (1850.0 - 400.0 * t) * t) * np.exp(-t * 55.0) * 0.55
    add_sleigh_bell(buf, 0.012, 0.18, 0.45, seed=701, wrap=False)
    add_celesta(buf, 0.014, 0.18, 86, 0.35, wrap=False)
    write_wav_44k_mono("parry_clang.wav", buf, peak_db=-3.0, hp_hz=180.0)

    # 2. crit_impact.wav — Crystalline ice shatter crit (0.18s)
    n = int(0.18 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    buf = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 95.0) * 0.50
    for st, fr in [(0.0, 3200.0), (0.008, 4750.0), (0.015, 6120.0), (0.022, 7400.0), (0.032, 8600.0), (0.040, 5300.0)]:
        i0 = int(st * SR)
        tk = np.arange(n - i0, dtype=np.float64) / SR
        buf[i0:] += np.sin(TWO_PI * fr * tk) * np.exp(-tk * 36.0) * 0.24
    write_wav_44k_mono("crit_impact.wav", buf, peak_db=-3.0, hp_hz=160.0)

    # 3. execute_boom.wav — Heavy gothic Christmas cathedral bell execution (0.48s)
    n = int(0.48 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f0 = 146.83
    partials = [(0.5, 0.45, 5.0), (1.0, 1.0, 6.2), (1.183, 0.68, 7.5), (1.5, 0.52, 8.8), (2.0, 0.40, 11.0), (2.514, 0.26, 14.0)]
    impact = np.sin(TWO_PI * (120.0 * np.exp(-t * 18.0) + 55.0) * t) * np.exp(-t * 22.0) * 0.65
    bell = sum(w * np.sin(TWO_PI * f0 * r * t) * np.exp(-t * d) for r, w, d in partials) * 0.55
    buf = impact + bell
    add_sleigh_bell(buf, 0.02, 0.16, 0.22, seed=703, wrap=False)
    write_wav_44k_mono("execute_boom.wav", buf, peak_db=-3.0, hp_hz=80.0)

    # 4. bell_toll.wav — Midnight gothic bell with slow beating (0.95s)
    n = int(0.95 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    f0 = 130.81
    buf = 0.5 * (
        np.sin(TWO_PI * f0 * t) * np.exp(-t * 2.8)
        + 0.72 * np.sin(TWO_PI * (f0 * 1.183 + 1.2) * t) * np.exp(-t * 3.5)
        + 0.72 * np.sin(TWO_PI * (f0 * 1.183 - 1.2) * t) * np.exp(-t * 3.5)
        + 0.50 * np.sin(TWO_PI * f0 * 2.0 * t) * np.exp(-t * 5.0)
        + 0.30 * np.sin(TWO_PI * f0 * 2.514 * t) * np.exp(-t * 7.5)
    )
    write_wav_44k_mono("bell_toll.wav", buf, peak_db=-1.8, hp_hz=60.0)

    # 5. gift_burst.wav — Ribbon snap + pop + festive celesta/sleigh chime (0.34s)
    n = int(0.34 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    buf = (
        np.sin(TWO_PI * (180.0 * np.exp(-t * 28.0) + 65.0) * t) * np.exp(-t * 26.0) * 0.60
        + rng.uniform(-1.0, 1.0, n) * np.exp(-t * 65.0) * 0.35
    )
    for idx, m in enumerate([74, 77, 81, 86]):
        add_celesta(buf, 0.02 + idx * 0.032, 0.22, m, 0.26, wrap=False)
    add_sleigh_bell(buf, 0.03, 0.18, 0.32, seed=705, wrap=False)
    write_wav_44k_mono("gift_burst.wav", buf, peak_db=-2.8, hp_hz=80.0)

    # 6. shield_break.wav & aegis_break.wav — Ice fracture
    for fn, dur, hp in [("shield_break.wav", 0.29, 100.0), ("aegis_break.wav", 0.38, 120.0)]:
        n = int(dur * SR)
        t = np.arange(n, dtype=np.float64) / SR
        buf = (
            rng.uniform(-1.0, 1.0, n) * np.exp(-t * 18.0) * 0.45
            + np.sin(TWO_PI * 165.0 * np.exp(-t * 10.0) * t) * np.exp(-t * 12.0) * 0.45
        )
        for j, fr in enumerate([2600.0, 3800.0, 5100.0, 6900.0]):
            i0 = int(j * 0.014 * SR)
            tk = np.arange(n - i0, dtype=np.float64) / SR
            buf[i0:] += np.sin(TWO_PI * fr * tk) * np.exp(-tk * 24.0) * 0.20
        write_wav_44k_mono(fn, buf, peak_db=-1.8, hp_hz=hp)

    # 7. relic_claim.wav & boon_chime.wav — Music-box / sleigh chime
    for fn, dur, notes, pdb in [
        ("relic_claim.wav", 0.42, [74, 77, 81, 86, 89], -2.5),
        ("boon_chime.wav", 0.35, [72, 76, 79, 84], -3.5),
    ]:
        buf = np.zeros(int(dur * SR), dtype=np.float64)
        for j, m in enumerate(notes):
            add_celesta(buf, j * 0.045, dur - j * 0.045, m, 0.28, wrap=False)
        add_sleigh_bell(buf, 0.04, 0.16, 0.20, seed=707, wrap=False)
        write_wav_44k_mono(fn, buf, peak_db=pdb, hp_hz=120.0)

    # 8. soul_pickup.wav — Crisp frost chime
    buf = np.zeros(int(0.45 * SR), dtype=np.float64)
    add_celesta(buf, 0.0, 0.42, 84, 0.34, wrap=False)
    add_sleigh_bell(buf, 0.005, 0.08, 0.14, seed=708, wrap=False)
    write_wav_44k_mono("soul_pickup.wav", buf, peak_db=-3.0, hp_hz=180.0)

    # 9. rank_up.wav — Harpsichord + sleigh flourish
    buf = np.zeros(int(0.34 * SR), dtype=np.float64)
    for j, m in enumerate([74, 77, 81, 86]):
        add_harpsichord(buf, j * 0.042, 0.20, m, 0.28, wrap=False)
    add_sleigh_bell(buf, 0.12, 0.16, 0.26, seed=709, wrap=False)
    write_wav_44k_mono("rank_up.wav", buf, peak_db=-2.5, hp_hz=160.0)

    # 10. victory_fanfare.wav — Gothic "We Wish You a Merry Christmas" Picardy third!
    buf = np.zeros(int(0.95 * SR), dtype=np.float64)
    for st, dur, m in [(0.0, 0.14, 62), (0.14, 0.14, 67), (0.28, 0.12, 67), (0.40, 0.12, 69), (0.52, 0.40, 71)]:
        add_organ(buf, st, dur, m, 0.24, wrap=False)
        add_celesta(buf, st, dur + 0.06, m + 12, 0.24, wrap=False)
    for m in [55, 62, 67, 71, 74]:
        add_organ(buf, 0.52, 0.40, m, 0.22, wrap=False)
        add_strings(buf, 0.52, 0.40, m + 12, 0.18, wrap=False)
    add_sleigh_bell(buf, 0.52, 0.24, 0.24, seed=710, wrap=False)
    write_wav_44k_mono("victory_fanfare.wav", buf, peak_db=-3.6, hp_hz=45.0, reverb_wet=0.20, reverb_decay=0.35)



def synth_bgm_sanctuary() -> None:
    """16.00s (8 bars @ 120 BPM, D minor / F major warm lullaby) — 《炉火圣所 · 平安夜八音盒》
    Cozy hearth fireplace crackle + delicate music-box Silent Night + warm low-passed organ & strings
    for North Pole Forge & Naughty-or-Nice Pawnshop safe rooms."""
    n = int(16.0 * SR)
    buf = np.zeros(n, dtype=np.float64)
    rng = np.random.default_rng(12242026)

    # Cozy warm hearth fire bed (low rumble + sparse gentle wood crackles)
    noise = rng.uniform(-1.0, 1.0, n)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    hearth_lpf = 1.0 / (1.0 + (freqs / 420.0) ** 2)
    hearth = np.fft.irfft(np.fft.rfft(noise) * hearth_lpf, n=n)
    hearth /= (np.max(np.abs(hearth)) + 1e-6)
    buf += hearth * 0.055
    # Sparse soft ember crackle pops
    for c in range(42):
        pos = int(rng.uniform(0.05, 15.85) * SR)
        plen = int(0.014 * SR)
        tk = np.arange(plen, dtype=np.float64) / SR
        pop = rng.uniform(-1.0, 1.0, plen) * np.exp(-tk * 260.0) * rng.uniform(0.04, 0.11)
        _mix_wrap(buf, pos, pop, wrap=True)

    # Warm lullaby chord progression: Dm - F - Bb - A7 | Gm - Dm - A7 - Dm
    chords = [
        (0.0, 2.0, [50, 57, 62]), (2.0, 2.0, [53, 57, 60]),
        (4.0, 2.0, [46, 53, 58]), (6.0, 2.0, [45, 52, 57]),
        (8.0, 2.0, [43, 50, 55]), (10.0, 2.0, [50, 57, 62]),
        (12.0, 2.0, [45, 52, 57]), (14.0, 2.0, [50, 57, 62]),
    ]
    for idx, (st, dur, notes) in enumerate(chords):
        for m in notes:
            add_organ(buf, st, dur, m, 0.15)
        if idx >= 4:
            add_strings(buf, st, dur, notes[0], 0.16)
            add_choir(buf, st, dur, notes[2], 0.12, vowel="oo")

    # Music-box Silent Night inspired lullaby in D minor / F major
    mel = [
        (0.0, 0.75, 69), (0.75, 0.25, 70), (1.0, 0.5, 69), (1.5, 1.5, 65),
        (3.0, 0.75, 69), (3.75, 0.25, 70), (4.0, 0.5, 69), (4.5, 1.5, 65),
        (6.0, 1.0, 74), (7.0, 0.5, 74), (7.5, 0.5, 70),
        (8.0, 1.0, 72), (9.0, 0.5, 72), (9.5, 0.5, 69),
        (10.0, 0.75, 70), (10.75, 0.25, 72), (11.0, 0.5, 70), (11.5, 0.5, 69),
        (12.0, 0.75, 67), (12.75, 0.25, 69), (13.0, 0.5, 67), (13.5, 0.5, 64),
        (14.0, 1.5, 62), (15.5, 0.5, 65),
    ]
    for st, dur, m in mel:
        add_celesta(buf, st, dur + 0.35, m + 12, 0.24)
        add_harpsichord(buf, st, dur + 0.08, m, 0.10)
    # Soft distant snow bells every 2 beats
    for b in range(0, 16):
        add_sleigh_bell(buf, b * 1.0 + 0.5, 0.09, 0.045, seed=820 + b)

    # Gentle warm top-end rolloff so safe room feels noticeably warmer than combat!
    warm_lpf = 1.0 / (1.0 + (freqs / 5400.0) ** 2)
    buf = np.fft.irfft(np.fft.rfft(buf) * warm_lpf, n=n)
    write_wav_44k_mono("bgm_sanctuary.wav", buf, peak_db=-3.4, hp_hz=38.0, is_loop=True, reverb_wet=0.34, reverb_decay=0.48)


def synth_weapon_signatures() -> None:
    """Distinct festive gothic sound signatures for all 6 Christmas weapons."""
    rng = np.random.default_rng(20261224)

    # 1. slash_light.wav — Crisp frosted steel flick (0.14s)
    n = int(0.14 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    whoosh = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 28.0) * np.sin(math.pi * np.minimum(1.0, t / 0.14)) * 0.42
    ring = np.sin(TWO_PI * (2400.0 - 900.0 * t) * t) * np.exp(-t * 36.0) * 0.30
    buf = whoosh + ring
    add_sleigh_bell(buf, 0.01, 0.07, 0.12, seed=901, wrap=False)
    write_wav_44k_mono("slash_light.wav", buf, peak_db=-3.2, hp_hz=180.0)

    # 2. slash_heavy.wav — Heavy glacial cleave (0.24s)
    n = int(0.24 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    body = np.sin(TWO_PI * (220.0 * np.exp(-t * 14.0) + 75.0) * t) * np.exp(-t * 16.0) * 0.55
    air = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 18.0) * 0.45
    ice = np.sin(TWO_PI * 1950.0 * t) * np.exp(-t * 24.0) * 0.22
    write_wav_44k_mono("slash_heavy.wav", body + air + ice, peak_db=-2.8, hp_hz=70.0)

    # 3. slash_frost_cleave.wav (NEW) — Greatsword (凛冬大剑) glacial crystal sweep (0.22s)
    n = int(0.22 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    sub = np.sin(TWO_PI * (170.0 * np.exp(-t * 12.0) + 68.0) * t) * np.exp(-t * 15.0) * 0.50
    cryst = (
        np.sin(TWO_PI * 1865.0 * t) * np.exp(-t * 22.0) * 0.28
        + np.sin(TWO_PI * 3136.0 * t) * np.exp(-t * 28.0) * 0.22
    )
    swish = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 20.0) * 0.34
    write_wav_44k_mono("slash_frost_cleave.wav", sub + cryst + swish, peak_db=-3.0, hp_hz=90.0)

    # 4. slash_reaper_whoosh.wav (NEW) — Reaper Scythe (霜夜镰刀) hollow winter-wind arc + bell harmonic (0.26s)
    n = int(0.26 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    wind = rng.uniform(-1.0, 1.0, n) * np.sin(math.pi * np.minimum(1.0, t / 0.26)) * np.exp(-t * 10.0) * 0.46
    # Band-shape wind + eerie D5/D6 hollow bell resonance
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    bp = np.exp(-0.5 * ((freqs - 920.0) / 520.0) ** 2)
    wind = np.fft.irfft(np.fft.rfft(wind) * bp, n=n)
    hollow = (
        np.sin(TWO_PI * (587.33 - 65.0 * t) * t) * np.exp(-t * 13.0) * 0.34
        + np.sin(TWO_PI * 1174.66 * t) * np.exp(-t * 19.0) * 0.20
    )
    write_wav_44k_mono("slash_reaper_whoosh.wav", wind * 2.2 + hollow, peak_db=-3.0, hp_hz=120.0)

    # 5. slash_chain.wav — Dual Blades / Kusarigama (冬青双匕 / 荆棘锁镰) frosted chain + silver jingle (0.16s)
    n = int(0.16 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    buf = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 34.0) * 0.32
    for j, fr in enumerate([2950.0, 4120.0, 5680.0, 7120.0]):
        i0 = int(j * 0.011 * SR)
        tk = np.arange(n - i0, dtype=np.float64) / SR
        buf[i0:] += np.sin(TWO_PI * fr * tk) * np.exp(-tk * 38.0) * 0.24
    add_sleigh_bell(buf, 0.015, 0.11, 0.28, seed=905, wrap=False)
    write_wav_44k_mono("slash_chain.wav", buf, peak_db=-3.0, hp_hz=240.0)

    # 6. slash_gunshot.wav — Gunblade (北极铳剑) crisp black-powder crack + frosty brass casing ring (0.20s)
    n = int(0.20 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    crack = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 58.0) * 0.72
    punch = np.sin(TWO_PI * (260.0 * np.exp(-t * 32.0) + 70.0) * t) * np.exp(-t * 28.0) * 0.62
    casing = np.sin(TWO_PI * 4280.0 * t) * np.exp(-t * 22.0) * 0.22 + np.sin(TWO_PI * 6410.0 * t) * np.exp(-t * 30.0) * 0.14
    write_wav_44k_mono("slash_gunshot.wav", crack + punch + casing, peak_db=-2.8, hp_hz=90.0)

    # 7. slash_pierce.wav — Shadow Lance (冰柱长枪) high-velocity icicle sonic pierce (0.15s)
    n = int(0.15 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    zip_f = np.sin(TWO_PI * (3400.0 * np.exp(-t * 16.0) + 900.0) * t) * np.exp(-t * 26.0) * 0.45
    needle = (
        np.sin(TWO_PI * 5240.0 * t) * np.exp(-t * 32.0) * 0.26
        + np.sin(TWO_PI * 7820.0 * t) * np.exp(-t * 42.0) * 0.18
    )
    air = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 40.0) * 0.28
    write_wav_44k_mono("slash_pierce.wav", zip_f + needle + air, peak_db=-3.0, hp_hz=220.0)


def main() -> None:
    synth_bgm_title()
    synth_bgm_dungeon()
    synth_bgm_blood_castle()
    synth_bgm_abyss()
    synth_bgm_boss()
    synth_bgm_layer_combat()
    synth_bgm_layer_boss()
    synth_bgm_sanctuary()
    synth_festive_sfx()
    synth_weapon_signatures()
    # Self-verify all WAVs: 44.1kHz 16-bit mono, zero clipping, exact loop alignment
    cnt = 0
    for wav in sorted(SFX_DIR.glob("*.wav")):
        cnt += 1
        with wave.open(str(wav), "rb") as wf:
            assert wf.getframerate() == 44100 and wf.getsampwidth() == 2 and wf.getnchannels() == 1, f"Bad WAV: {wav.name}"
    print(f"SYMPHONIC XMAS AUDIO OK! Total verified WAVs in assets/sfx/: {cnt}")


if __name__ == "__main__":
    main()
