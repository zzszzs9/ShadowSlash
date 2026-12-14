#!/usr/bin/env python3
"""NumPy-accelerated 44.1kHz 16-bit mono dark-gothic symphonic synthesizer for ShadowSlash v35.0 (Mainline).
Original dark-fantasy baroque/symphonic themes (16s A-B form / 12s Boss form), seamless wrap-around
Cathedral Reverb, bowed gothic strings, formant choir, pipe organ, harpsichord, tubular bells,
hearth sanctuary theme, and 6 distinct original weapon signature slash SFX."""
import math
import wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SFX_DIR = ROOT / "assets" / "sfx"
SR = 44100
TWO_PI = 2.0 * math.pi


def note_freq(midi: int) -> float:
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def highpass(buf: np.ndarray, cutoff_hz: float) -> np.ndarray:
    if cutoff_hz <= 0.0 or len(buf) == 0:
        return buf
    n = len(buf)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    spec = np.fft.rfft(buf)
    ratio = freqs / max(1.0, cutoff_hz)
    gain = (ratio ** 2) / (1.0 + ratio ** 2)
    gain[0] = 0.0
    return np.fft.irfft(spec * gain, n=n)


def apply_cathedral_reverb(buf: np.ndarray, wet: float = 0.28, decay: float = 0.44, is_loop: bool = True) -> np.ndarray:
    if wet <= 0.0 or len(buf) == 0:
        return buf
    n = len(buf)
    taps = [
        (0.023, 0.42), (0.037, 0.36), (0.053, 0.31), (0.079, 0.27),
        (0.113, 0.23), (0.157, 0.19), (0.211, 0.16), (0.283, 0.13),
        (0.367, 0.10), (0.461, 0.08), (0.587, 0.06), (0.719, 0.045),
    ]
    rev = np.zeros(n, dtype=np.float64)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    damp = 1.0 / (1.0 + (freqs / 3200.0) ** 2)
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
    buf = buf - np.mean(buf)
    if hp_hz > 0.0:
        buf = highpass(buf, hp_hz)
    drive = 1.28
    buf = np.tanh(buf * drive) / math.tanh(drive)
    peak = float(np.max(np.abs(buf))) or 1e-6
    target = 10.0 ** (peak_db / 20.0)
    buf = buf * (target / peak)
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
    with wave.open(str(SFX_DIR / filename), "wb") as wf:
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
    stops = [(0.5, 0.44), (1.0, 1.0), (1.003, 0.35), (2.0, 0.42), (3.0, 0.18), (4.0, 0.09)]
    sig = np.zeros(n, dtype=np.float64)
    for mult, w in stops:
        sig += w * np.sin(TWO_PI * f * mult * vib * t)
    _mix_wrap(buf, i0, sig * (amp * 0.38) * env, wrap=wrap)


def add_strings(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.22, wrap: bool = True) -> None:
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    att = min(n // 2, max(1, int(0.095 * SR)))
    rel = min(n // 2, max(1, int(0.11 * SR)))
    env = np.ones(n, dtype=np.float64)
    env[:att] = 0.5 * (1.0 - np.cos(math.pi * np.linspace(0.0, 1.0, att)))
    env[n - rel:] = 0.5 * (1.0 + np.cos(math.pi * np.linspace(0.0, 1.0, rel)))
    vib = 1.0 + 0.0042 * np.sin(TWO_PI * 5.3 * t) * np.minimum(1.0, t / 0.25)
    sig = np.zeros(n, dtype=np.float64)
    for detune, ph in [(0.996, 0.0), (1.0, 1.1), (1.004, 2.3)]:
        fd = f * detune
        for h in range(1, 7):
            if fd * h > 6800.0:
                break
            sig += (1.0 / (h ** 1.25)) * np.sin(TWO_PI * fd * h * vib * t + ph * h)
    _mix_wrap(buf, i0, sig * (amp * 0.19) * env, wrap=wrap)


def add_choir(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.20,
              vowel: str = "ah", wrap: bool = True) -> None:
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    att = min(n // 2, max(1, int(0.14 * SR)))
    rel = min(n // 2, max(1, int(0.16 * SR)))
    env = np.ones(n, dtype=np.float64)
    env[:att] = np.sin(0.5 * math.pi * np.linspace(0.0, 1.0, att))
    env[n - rel:] = np.cos(0.5 * math.pi * np.linspace(0.0, 1.0, rel))
    vib = 1.0 + 0.005 * np.sin(TWO_PI * 5.0 * t)
    formants = [(680.0, 130.0, 1.0), (1160.0, 170.0, 0.72), (2500.0, 260.0, 0.28)] if vowel == "ah" else [
        (350.0, 100.0, 1.0), (800.0, 140.0, 0.55), (2300.0, 240.0, 0.18)
    ]
    sig = np.zeros(n, dtype=np.float64)
    for detune in (0.995, 1.005):
        fd = f * detune
        for h in range(1, 14):
            fh = fd * h
            if fh > 4600.0:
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


def add_harp(buf: np.ndarray, start_s: float, dur_s: float, midi: int, amp: float = 0.22, wrap: bool = True) -> None:
    """Warm dark gothic harp / lute pluck."""
    f = note_freq(midi)
    i0 = int(round(start_s * SR))
    n = max(1, int(round(dur_s * SR)))
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 3.4) * np.minimum(1.0, np.arange(n) / 45.0)
    sig = (
        1.0 * np.sin(TWO_PI * f * t)
        + 0.42 * np.exp(-t * 5.2) * np.sin(TWO_PI * f * 2.0 * t)
        + 0.16 * np.exp(-t * 9.5) * np.sin(TWO_PI * f * 3.0 * t)
    )
    _mix_wrap(buf, i0, sig * (amp * 0.54) * env, wrap=wrap)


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
    rng = np.random.default_rng(seed)
    i0 = int(round(start_s * SR))
    n = int(0.11 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    body = np.sin(TWO_PI * (210.0 * np.exp(-t * 28.0) + 120.0) * t) * np.exp(-t * 36.0) * 0.45
    wire = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 48.0) * 0.55
    _mix_wrap(buf, i0, (body + wire) * amp, wrap=wrap)


# ==============================================================================
# ORIGINAL DARK-GOTHIC SYMPHONIC BGM SUITE (v35.0 ABYSSAL SYMPHONY)
# ==============================================================================

def synth_bgm_title() -> None:
    """16.00s (8 bars @ 120 BPM, D minor) — 《断魂序曲 · 灰烬挽歌》"""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    chords = [
        (0.0, 2.0, [50, 57, 62]), (2.0, 2.0, [46, 53, 58]),
        (4.0, 2.0, [43, 50, 55]), (6.0, 2.0, [45, 52, 61]),
        (8.0, 2.0, [50, 57, 62]), (10.0, 2.0, [48, 55, 60]),
        (12.0, 2.0, [46, 53, 58]), (14.0, 2.0, [45, 52, 61]),
    ]
    for idx, (st, dur, notes) in enumerate(chords):
        for m in notes:
            add_organ(buf, st, dur, m, 0.22)
        add_choir(buf, st, dur, notes[2], 0.16 if idx < 4 else 0.22, vowel="oo" if idx % 2 == 0 else "ah")
        if idx >= 4:
            add_strings(buf, st, dur, notes[0] - 12, 0.20)
            add_strings(buf, st, dur, notes[2] + 12, 0.18)
            add_tubular_bell(buf, st, 1.9, notes[0] + 12, 0.18)

    mel_a = [
        (0.0, 1.0, 62), (1.0, 0.5, 65), (1.5, 0.5, 69),
        (2.0, 1.0, 70), (3.0, 0.5, 69), (3.5, 0.5, 65),
        (4.0, 1.0, 67), (5.0, 0.5, 65), (5.5, 0.5, 64),
        (6.0, 1.5, 61), (7.5, 0.5, 64),
    ]
    mel_b = [
        (8.0, 1.0, 74), (9.0, 0.5, 72), (9.5, 0.5, 70),
        (10.0, 1.0, 69), (11.0, 0.5, 67), (11.5, 0.5, 65),
        (12.0, 1.0, 70), (13.0, 0.5, 69), (13.5, 0.5, 67),
        (14.0, 1.5, 69), (15.5, 0.5, 61),
    ]
    for st, dur, m in mel_a:
        add_harp(buf, st, dur + 0.25, m + 12, 0.24)
        add_strings(buf, st, dur + 0.1, m, 0.18)
    for st, dur, m in mel_b:
        add_strings(buf, st, dur + 0.15, m, 0.24)
        add_harpsichord(buf, st, dur, m + 12, 0.16)
    write_wav_44k_mono("bgm_title.wav", buf, peak_db=-3.2, hp_hz=35.0, is_loop=True, reverb_wet=0.32, reverb_decay=0.48)


def synth_bgm_dungeon() -> None:
    """16.00s (8 bars @ 120 BPM, E minor) — 《灰烬圣殿 · 潜行哀歌》"""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    bass = [
        (0.0, 52), (1.0, 52), (2.0, 48), (3.0, 47), (4.0, 52), (5.0, 50), (6.0, 48), (7.0, 47),
        (8.0, 52), (9.0, 55), (10.0, 54), (11.0, 52), (12.0, 48), (13.0, 47), (14.0, 45), (15.0, 47),
    ]
    for idx, (st, m) in enumerate(bass):
        add_organ(buf, st, 0.94, m, 0.24)
        add_timpani(buf, st, m - 12, 0.24 if idx % 2 == 0 else 0.16)
        if idx >= 8:
            add_strings(buf, st, 0.96, m, 0.20)
            if idx % 2 == 0:
                add_snare_tick(buf, st + 0.5, 0.11, seed=110 + idx)

    # Baroque stalking arpeggio + somber A/B motif in E minor
    arp = [64, 67, 71, 76, 71, 67, 64, 66]
    for i in range(64):
        add_harpsichord(buf, i * 0.25, 0.24, arp[i % len(arp)], 0.15 if i % 2 == 0 else 0.10)
    lead_a = [
        (0.0, 0.75, 76), (0.75, 0.25, 79), (1.0, 1.0, 78), (2.0, 0.75, 76), (2.75, 0.25, 74), (3.0, 1.0, 71),
        (4.0, 0.75, 72), (4.75, 0.25, 76), (5.0, 1.0, 74), (6.0, 1.0, 72), (7.0, 1.0, 71),
    ]
    lead_b = [
        (8.0, 0.75, 79), (8.75, 0.25, 83), (9.0, 1.0, 81), (10.0, 0.75, 79), (10.75, 0.25, 78), (11.0, 1.0, 76),
        (12.0, 1.0, 79), (13.0, 0.5, 78), (13.5, 0.5, 76), (14.0, 1.0, 75), (15.0, 1.0, 71),
    ]
    for st, dur, m in lead_a:
        add_harp(buf, st, dur + 0.2, m, 0.24)
    for st, dur, m in lead_b:
        add_strings(buf, st, dur + 0.15, m, 0.24)
        add_harp(buf, st, dur + 0.15, m, 0.16)
    add_tubular_bell(buf, 8.0, 1.8, 64, 0.18)
    add_tubular_bell(buf, 12.0, 1.8, 59, 0.18)
    write_wav_44k_mono("bgm_dungeon.wav", buf, peak_db=-2.8, hp_hz=35.0, is_loop=True, reverb_wet=0.26, reverb_decay=0.42)


def synth_bgm_blood_castle() -> None:
    """16.00s (8 bars @ 120 BPM, E minor) — 《血月古堡 · 猩红进行曲》"""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    mel_a = [
        (0.0, 64), (0.5, 67), (1.0, 71), (1.5, 72), (2.0, 71), (2.5, 69), (3.0, 67), (3.5, 66),
        (4.0, 64), (4.5, 66), (5.0, 67), (5.5, 71), (6.0, 72), (6.5, 71), (7.0, 69), (7.5, 66),
    ]
    mel_b = [
        (8.0, 76), (8.5, 74), (9.0, 72), (9.5, 71), (10.0, 72), (10.5, 74), (11.0, 76), (11.5, 79),
        (12.0, 78), (12.5, 76), (13.0, 74), (13.5, 72), (14.0, 71), (14.5, 69), (15.0, 66), (15.5, 71),
    ]
    for st, m in mel_a:
        add_organ(buf, st, 0.48, m, 0.24)
        add_harpsichord(buf, st, 0.42, m + 12, 0.19)
    for st, m in mel_b:
        add_organ(buf, st, 0.48, m, 0.25)
        add_strings(buf, st, 0.52, m, 0.24)
        add_harpsichord(buf, st, 0.42, m - 12, 0.16)
    roots = [40, 40, 45, 43, 40, 43, 48, 47, 48, 47, 45, 43, 45, 43, 42, 47]
    for b, root in enumerate(roots):
        t = b * 1.0
        add_organ(buf, t, 0.96, root, 0.28)
        add_timpani(buf, t, root, 0.30)
        add_snare_tick(buf, t + 0.5, 0.16 if b >= 8 else 0.12, seed=320 + b)
        add_harpsichord(buf, t + 0.25, 0.22, root + 19, 0.12)
        add_harpsichord(buf, t + 0.75, 0.22, root + 24, 0.12)
        if b in (8, 12):
            add_choir(buf, t, 2.0, root + 24, 0.21, vowel="ah")
            add_tubular_bell(buf, t, 1.9, root + 24, 0.20)
    write_wav_44k_mono("bgm_blood_castle.wav", buf, peak_db=-2.6, hp_hz=35.0, is_loop=True, reverb_wet=0.24, reverb_decay=0.40)


def synth_bgm_abyss() -> None:
    """16.00s (8 bars @ 120 BPM, E Phrygian/minor — locked to bgm_layer_combat!) — 《无光深渊 · 镜渊镇魂曲》"""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    mel_a = [
        (0.0, 64), (1.0, 65), (2.0, 64), (3.0, 62), (4.0, 64), (5.0, 67), (6.0, 65), (7.0, 64),
    ]
    mel_b = [
        (8.0, 71), (9.0, 72), (10.0, 71), (11.0, 69), (12.0, 67), (13.0, 65), (14.0, 64), (15.0, 66),
    ]
    for st, m in mel_a:
        add_organ(buf, st, 0.98, m, 0.23)
        add_harp(buf, st, 0.85, m + 12, 0.20)
    for st, m in mel_b:
        add_organ(buf, st, 0.98, m, 0.24)
        add_strings(buf, st, 1.0, m + 12, 0.22)
        add_choir(buf, st, 1.0, m, 0.22, vowel="ah")
    roots = [40, 41, 40, 38, 40, 43, 41, 40, 47, 48, 47, 45, 43, 41, 40, 47]
    for b, root in enumerate(roots):
        t = b * 1.0
        add_organ(buf, t, 0.98, root, 0.29)
        add_harp(buf, t + 0.5, 0.42, root + 19, 0.13)
        if b % 2 == 0:
            add_choir(buf, t, 1.95, root + 24, 0.19, vowel="oo")
            add_timpani(buf, t, root, 0.24 if b >= 8 else 0.16)
        if b in (0, 8):
            add_tubular_bell(buf, t, 2.2, root + 24, 0.22)
    write_wav_44k_mono("bgm_abyss.wav", buf, peak_db=-2.8, hp_hz=35.0, is_loop=True, reverb_wet=0.34, reverb_decay=0.50)


def synth_bgm_boss() -> None:
    """12.00s (8 bars @ 160 BPM, G minor) — 《血月终焉 · 绝境狂想》"""
    buf = np.zeros(int(12.0 * SR), dtype=np.float64)
    beat = 0.375
    ostinato = [67, 70, 74, 73]  # G4-Bb4-D5-C#5 (ferocious gothic tritone bite)
    bass_prog = [43, 41, 39, 38, 43, 41, 39, 38]
    climax_phrases = [
        [74, 75, 74, 70],
        [79, 77, 75, 74],
        [72, 74, 70, 69],
        [74, 73, 70, 69],
    ]
    for bar in range(8):
        bar_t = bar * 4 * beat
        b_note = bass_prog[bar]
        add_organ(buf, bar_t, 4 * beat - 0.02, b_note, 0.30)
        add_organ(buf, bar_t, 4 * beat - 0.02, b_note + 12, 0.20)
        if bar >= 4:
            add_tubular_bell(buf, bar_t, 1.45, b_note + 24, 0.22)
            add_choir(buf, bar_t, 4 * beat, b_note + 24, 0.23, vowel="ah")
        for rep in range(2):
            t0 = bar_t + rep * 2 * beat
            times = [0.0, 0.1875, 0.375, 0.5625]
            for dt, m in zip(times, ostinato):
                add_harpsichord(buf, t0 + dt, 0.22, m, 0.23)
                add_organ(buf, t0 + dt, 0.18, m - 12, 0.14)
            if bar >= 4:
                c_phrase = climax_phrases[bar - 4]
                for dt, cm in zip(times, c_phrase):
                    add_strings(buf, t0 + dt, 0.30, cm, 0.26)
            add_timpani(buf, t0, b_note, 0.34)
            add_snare_tick(buf, t0 + 0.375, 0.18 if bar >= 4 else 0.13, seed=450 + bar * 4 + rep)
    write_wav_44k_mono("bgm_boss.wav", buf, peak_db=-2.4, hp_hz=35.0, is_loop=True, reverb_wet=0.24, reverb_decay=0.38)


def synth_bgm_mirror_boss() -> None:
    """12.00s (8 bars @ 160 BPM, G minor — locked to bgm_layer_boss!) — 《镜渊终章 · 宿命二重奏》"""
    buf = np.zeros(int(12.0 * SR), dtype=np.float64)
    beat = 0.375
    # Mirror-inverted gothic arpeggio motif in G minor (G-Bb-D-F# / D-Bb-G-A)
    arp_a = [67, 74, 70, 66]   # G4-D5-Bb4-F#4
    arp_b = [79, 74, 70, 69]   # G5-D5-Bb4-A4
    bass_prog = [43, 39, 36, 38, 43, 41, 39, 38]  # G2-Eb2-C2-D2 | G2-F2-Eb2-D2
    mirror_duet = [
        [79, 78, 74, 75],
        [74, 72, 70, 69],
        [75, 74, 72, 70],
        [74, 78, 79, 74],
    ]
    for bar in range(8):
        bar_t = bar * 4 * beat
        b_note = bass_prog[bar]
        add_organ(buf, bar_t, 4 * beat - 0.02, b_note, 0.25)
        add_organ(buf, bar_t, 4 * beat - 0.02, b_note + 12, 0.16)
        if bar in (0, 4):
            add_tubular_bell(buf, bar_t, 1.55, b_note + 24, 0.20)
        if bar >= 4:
            add_choir(buf, bar_t, 4 * beat, b_note + 24, 0.20, vowel="ah")
        else:
            add_choir(buf, bar_t, 4 * beat, b_note + 19, 0.13, vowel="oo")
        arp = arp_b if bar >= 4 else arp_a
        for rep in range(2):
            t0 = bar_t + rep * 2 * beat
            times = [0.0, 0.1875, 0.375, 0.5625]
            for dt, m in zip(times, arp):
                add_harpsichord(buf, t0 + dt, 0.20, m, 0.20)
                add_harp(buf, t0 + dt, 0.24, m - 12, 0.12)
            if bar >= 4:
                d_phrase = mirror_duet[bar - 4]
                for dt, dm in zip(times, d_phrase):
                    add_strings(buf, t0 + dt, 0.28, dm, 0.22)
            add_timpani(buf, t0, b_note, 0.28)
            add_snare_tick(buf, t0 + 0.375, 0.16 if bar >= 4 else 0.11, seed=620 + bar * 4 + rep)
    write_wav_44k_mono("bgm_mirror_boss.wav", buf, peak_db=-2.4, hp_hz=35.0, is_loop=True, reverb_wet=0.25, reverb_decay=0.40)


def synth_bgm_sanctuary() -> None:
    """16.00s (8 bars @ 120 BPM, D minor) — 《余烬圣所 · 铁砧与当铺》"""
    n = int(16.0 * SR)
    buf = np.zeros(n, dtype=np.float64)
    rng = np.random.default_rng(35002026)
    noise = rng.uniform(-1.0, 1.0, n)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    hearth = np.fft.irfft(np.fft.rfft(noise) / (1.0 + (freqs / 400.0) ** 2), n=n)
    hearth /= (np.max(np.abs(hearth)) + 1e-6)
    buf += hearth * 0.055
    for _ in range(38):
        pos = int(rng.uniform(0.05, 15.85) * SR)
        plen = int(0.014 * SR)
        tk = np.arange(plen, dtype=np.float64) / SR
        _mix_wrap(buf, pos, rng.uniform(-1.0, 1.0, plen) * np.exp(-tk * 260.0) * rng.uniform(0.04, 0.10), wrap=True)

    chords = [
        (0.0, 2.0, [50, 57, 62]), (2.0, 2.0, [48, 55, 60]),
        (4.0, 2.0, [46, 53, 58]), (6.0, 2.0, [45, 52, 57]),
        (8.0, 2.0, [43, 50, 55]), (10.0, 2.0, [50, 57, 62]),
        (12.0, 2.0, [45, 52, 57]), (14.0, 2.0, [50, 57, 62]),
    ]
    for idx, (st, dur, notes) in enumerate(chords):
        for m in notes:
            add_organ(buf, st, dur, m, 0.15)
        if idx >= 4:
            add_strings(buf, st, dur, notes[0], 0.17)
            add_choir(buf, st, dur, notes[2], 0.13, vowel="oo")

    mel = [
        (0.0, 1.0, 69), (1.0, 0.5, 67), (1.5, 0.5, 65), (2.0, 1.5, 64), (3.5, 0.5, 62),
        (4.0, 1.0, 65), (5.0, 0.5, 64), (5.5, 0.5, 62), (6.0, 2.0, 61),
        (8.0, 1.0, 67), (9.0, 0.5, 69), (9.5, 0.5, 70), (10.0, 1.5, 69), (11.5, 0.5, 65),
        (12.0, 1.0, 64), (13.0, 0.5, 62), (13.5, 0.5, 61), (14.0, 2.0, 62),
    ]
    for st, dur, m in mel:
        add_harp(buf, st, dur + 0.35, m + 12, 0.25)
    buf = np.fft.irfft(np.fft.rfft(buf) / (1.0 + (freqs / 5200.0) ** 2), n=n)
    write_wav_44k_mono("bgm_sanctuary.wav", buf, peak_db=-3.4, hp_hz=38.0, is_loop=True, reverb_wet=0.34, reverb_decay=0.48)


def synth_bgm_layer_combat() -> None:
    """16.00s (705,600 frames, E minor, HP 260Hz) — Harmonically locked dynamic combat layer."""
    buf = np.zeros(int(16.0 * SR), dtype=np.float64)
    arp_a = [76, 79, 83, 88, 83, 79, 76, 79]
    arp_b = [76, 83, 88, 91, 88, 83, 79, 83]
    for i in range(64):
        t = i * 0.25
        pat = arp_a if i < 32 else arp_b
        add_harpsichord(buf, t, 0.20, pat[i % len(pat)], 0.19)
        if i % 2 == 1:
            add_snare_tick(buf, t, 0.14 if i % 4 == 3 else 0.08, seed=560 + i)
        if i >= 32 and i % 4 == 0:
            add_strings(buf, t, 0.45, pat[i % len(pat)] - 12, 0.16)
    write_wav_44k_mono("bgm_layer_combat.wav", buf, peak_db=-3.0, hp_hz=260.0, is_loop=True, reverb_wet=0.14, reverb_decay=0.32)


def synth_bgm_layer_boss() -> None:
    """12.00s (529,200 frames, G minor, HP 260Hz) — Boss Phase-2 gothic choir + double-time baroque drive."""
    buf = np.zeros(int(12.0 * SR), dtype=np.float64)
    motif_a = [79, 82, 86, 85, 86, 82, 79, 82]
    motif_b = [86, 87, 86, 82, 91, 89, 86, 85]
    for i in range(64):
        t = i * (12.0 / 64.0)
        mot = motif_a if i < 32 else motif_b
        add_harpsichord(buf, t, 0.17, mot[i % len(mot)], 0.21)
        if i % 2 == 1:
            add_snare_tick(buf, t, 0.15, seed=670 + i)
    for idx, m in enumerate([79, 77, 75, 74]):
        add_choir(buf, 6.0 + idx * 1.5, 1.48, m, 0.22, vowel="ah")
    write_wav_44k_mono("bgm_layer_boss.wav", buf, peak_db=-3.0, hp_hz=260.0, is_loop=True, reverb_wet=0.16, reverb_decay=0.32)


def synth_weapon_signatures() -> None:
    """Original dark-gothic sound signatures for all 6 ShadowSlash weapons."""
    rng = np.random.default_rng(35001024)

    # 1. slash_light.wav — Crisp dark-steel flick (0.14s)
    n = int(0.14 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    whoosh = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 28.0) * np.sin(math.pi * np.minimum(1.0, t / 0.14)) * 0.45
    ring = np.sin(TWO_PI * (2200.0 - 850.0 * t) * t) * np.exp(-t * 36.0) * 0.28
    write_wav_44k_mono("slash_light.wav", whoosh + ring, peak_db=-3.2, hp_hz=180.0)

    # 2. slash_heavy.wav — Heavy dark-iron cleave (0.24s)
    n = int(0.24 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    body = np.sin(TWO_PI * (205.0 * np.exp(-t * 14.0) + 68.0) * t) * np.exp(-t * 16.0) * 0.58
    air = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 18.0) * 0.46
    steel = np.sin(TWO_PI * 1680.0 * t) * np.exp(-t * 26.0) * 0.20
    write_wav_44k_mono("slash_heavy.wav", body + air + steel, peak_db=-2.8, hp_hz=70.0)

    # 3. slash_greatsword_cleave.wav (NEW) — 断魂大剑: weighty iron sweep + abyssal resonance (0.22s)
    n = int(0.22 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    sub = np.sin(TWO_PI * (155.0 * np.exp(-t * 11.0) + 58.0) * t) * np.exp(-t * 14.0) * 0.58
    edge = np.sin(TWO_PI * 1480.0 * t) * np.exp(-t * 22.0) * 0.24 + np.sin(TWO_PI * 2220.0 * t) * np.exp(-t * 28.0) * 0.16
    swish = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 19.0) * 0.36
    write_wav_44k_mono("slash_greatsword_cleave.wav", sub + edge + swish, peak_db=-3.0, hp_hz=75.0)

    # 4. slash_scythe_reap.wav (NEW) — 死神镰刀: spectral wind arc + hollow soul-bell harmonic (0.26s)
    n = int(0.26 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    wind = rng.uniform(-1.0, 1.0, n) * np.sin(math.pi * np.minimum(1.0, t / 0.26)) * np.exp(-t * 10.0) * 0.48
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    wind = np.fft.irfft(np.fft.rfft(wind) * np.exp(-0.5 * ((freqs - 860.0) / 480.0) ** 2), n=n)
    hollow = (
        np.sin(TWO_PI * (523.25 - 60.0 * t) * t) * np.exp(-t * 13.0) * 0.34
        + np.sin(TWO_PI * 1046.5 * t) * np.exp(-t * 19.0) * 0.18
    )
    write_wav_44k_mono("slash_scythe_reap.wav", wind * 2.2 + hollow, peak_db=-3.0, hp_hz=110.0)

    # 5. slash_chain.wav — 猩红双刃 / 缚影钩镰: whipping shadow-iron chain rattle (0.16s)
    n = int(0.16 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    buf = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 34.0) * 0.34
    for j, fr in enumerate([2780.0, 3920.0, 5410.0, 6850.0]):
        i0 = int(j * 0.011 * SR)
        tk = np.arange(n - i0, dtype=np.float64) / SR
        buf[i0:] += np.sin(TWO_PI * fr * tk) * np.exp(-tk * 38.0) * 0.25
    write_wav_44k_mono("slash_chain.wav", buf, peak_db=-3.0, hp_hz=220.0)

    # 6. slash_gunshot.wav — 劫灰铳刃: black-powder gunshot crack + brass shell ring (0.20s)
    n = int(0.20 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    crack = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 58.0) * 0.72
    punch = np.sin(TWO_PI * (250.0 * np.exp(-t * 32.0) + 66.0) * t) * np.exp(-t * 28.0) * 0.64
    casing = np.sin(TWO_PI * 4120.0 * t) * np.exp(-t * 22.0) * 0.20
    write_wav_44k_mono("slash_gunshot.wav", crack + punch + casing, peak_db=-2.8, hp_hz=90.0)

    # 7. slash_pierce.wav — 镇魂骑枪: high-velocity lance sonic pierce (0.15s)
    n = int(0.15 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    zip_f = np.sin(TWO_PI * (3200.0 * np.exp(-t * 16.0) + 860.0) * t) * np.exp(-t * 26.0) * 0.46
    needle = np.sin(TWO_PI * 4980.0 * t) * np.exp(-t * 32.0) * 0.24
    air = rng.uniform(-1.0, 1.0, n) * np.exp(-t * 40.0) * 0.28
    write_wav_44k_mono("slash_pierce.wav", zip_f + needle + air, peak_db=-3.0, hp_hz=210.0)
    # 8. slash_axe_cleave.wav — 噬渊战斧: heavy iron greataxe cleave + abyssal low thud (0.24s)
    n = int(0.24 * SR)
    t = np.arange(n, dtype=np.float64) / SR
    whoosh = rng.uniform(-1.0, 1.0, n) * np.sin(math.pi * np.minimum(1.0, t / 0.24)) * np.exp(-t * 11.0) * 0.56
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    whoosh = np.fft.irfft(np.fft.rfft(whoosh) * np.exp(-0.5 * ((freqs - 520.0) / 340.0) ** 2), n=n)
    thud = np.sin(TWO_PI * (145.0 * np.exp(-t * 18.0) + 46.0) * t) * np.exp(-t * 14.0) * 0.72
    iron = (
        np.sin(TWO_PI * 1180.0 * t) * np.exp(-t * 22.0) * 0.24
        + np.sin(TWO_PI * 1760.0 * t) * np.exp(-t * 28.0) * 0.16
    )
    write_wav_44k_mono("slash_axe_cleave.wav", whoosh * 2.0 + thud + iron, peak_db=-2.6, hp_hz=55.0)



def main() -> None:
    synth_bgm_title()
    synth_bgm_dungeon()
    synth_bgm_blood_castle()
    synth_bgm_abyss()
    synth_bgm_boss()
    synth_bgm_mirror_boss()
    synth_bgm_sanctuary()
    synth_bgm_layer_combat()
    synth_bgm_layer_boss()
    synth_weapon_signatures()
    cnt = 0
    for wav in sorted(SFX_DIR.glob("*.wav")):
        cnt += 1
        with wave.open(str(wav), "rb") as wf:
            assert wf.getframerate() == 44100 and wf.getsampwidth() == 2 and wf.getnchannels() == 1, f"Bad WAV: {wav.name}"
    print(f"MAINLINE SYMPHONIC AUDIO OK! Total verified WAVs in assets/sfx/: {cnt}")


if __name__ == "__main__":
    main()
