#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Generador reproducible de SFX sintéticos de alta calidad para Tropas en miniatura.

Genera en Assets/Audio/sfx/ los efectos diseñados a medida (armas caricaturescas/militares,
fanfarrias, monedas, CRT, radar, ricochet, muerte chibi, recarga, granada) en formato
Ogg Vorbis (.ogg, 44.1 kHz mono) usando numpy + wave + ffmpeg (via imageio_ffmpeg o PATH).
Si no hay ffmpeg disponible, guarda archivos .wav PCM 16-bit de respaldo.

Ejecución:
    python _dev/tools/gen_audio.py
"""

from __future__ import annotations

import math
import os
import shutil
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 44100
ROOT = Path(__file__).resolve().parents[2]
SFX_DIR = ROOT / "Assets" / "Audio" / "sfx"


def _find_ffmpeg() -> str | None:
    exe = shutil.which("ffmpeg")
    if exe:
        return exe
    try:
        import imageio_ffmpeg  # type: ignore

        return imageio_ffmpeg.get_ffmpeg_exe()
    except Exception:
        return None


FFMPEG = _find_ffmpeg()


# ---------------------------------------------------------------------------
# Utilidades DSP (filtros FFT precisos, envolventes, saturación suave, máster)
# ---------------------------------------------------------------------------

def _rng(seed: int) -> np.random.Generator:
    return np.random.default_rng(seed)


def _time(duration: float) -> np.ndarray:
    return np.arange(int(round(duration * SR)), dtype=np.float64) / SR


def _noise(n: int, seed: int) -> np.ndarray:
    return _rng(seed).standard_normal(n)


def _fft_filter(x: np.ndarray, low_hz: float | None = None, high_hz: float | None = None, order: float = 4.0) -> np.ndarray:
    """Filtro Butterworth suave en dominio frecuencial (fase cero, sin artefactos)."""
    n = len(x)
    nfft = 1 << (n - 1).bit_length()
    spec = np.fft.rfft(x, n=nfft)
    freqs = np.fft.rfftfreq(nfft, 1.0 / SR)
    gain = np.ones_like(freqs)
    eps = 1e-9
    if low_hz is not None and low_hz > 0.0:
        gain *= 1.0 / np.sqrt(1.0 + (low_hz / (freqs + eps)) ** (2.0 * order))
        gain[0] = 0.0
    if high_hz is not None and high_hz < SR * 0.5:
        gain *= 1.0 / np.sqrt(1.0 + (freqs / high_hz) ** (2.0 * order))
    return np.fft.irfft(spec * gain, n=nfft)[:n]


def _bandpass(x: np.ndarray, low_hz: float, high_hz: float, order: float = 3.0) -> np.ndarray:
    return _fft_filter(x, low_hz=low_hz, high_hz=high_hz, order=order)


def _resonant_peak(x: np.ndarray, center_hz: float, q: float = 4.0, boost_db: float = 8.0) -> np.ndarray:
    n = len(x)
    nfft = 1 << (n - 1).bit_length()
    spec = np.fft.rfft(x, n=nfft)
    freqs = np.fft.rfftfreq(nfft, 1.0 / SR)
    bw = max(10.0, center_hz / q)
    bell = np.exp(-0.5 * ((freqs - center_hz) / bw) ** 2)
    gain = 10.0 ** ((boost_db * bell) / 20.0)
    return np.fft.irfft(spec * gain, n=nfft)[:n]


def _env_exp(t: np.ndarray, attack: float, decay: float) -> np.ndarray:
    att = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    dec = np.exp(-np.maximum(t - attack, 0.0) / max(decay, 1e-5))
    return att * dec


def _env_ad(t: np.ndarray, attack: float, hold: float, decay: float) -> np.ndarray:
    e = np.ones_like(t)
    if attack > 0:
        e = np.minimum(e, np.clip(t / attack, 0.0, 1.0))
    after = np.maximum(t - attack - hold, 0.0)
    e *= np.exp(-after / max(decay, 1e-5))
    return e


def _chirp(t: np.ndarray, f0: float, f1: float, tau: float) -> np.ndarray:
    """Oscilador seno con barrido exponencial de frecuencia f0 -> f1."""
    k = np.exp(-t / max(tau, 1e-5))
    # Integral analítica de f1 + (f0 - f1) * exp(-t/tau)
    phase = 2.0 * np.pi * (f1 * t + (f0 - f1) * tau * (1.0 - k))
    return np.sin(phase)


def _brass_note(t: np.ndarray, freq: float, vibrato_hz: float = 5.5, vibrato_depth: float = 0.004) -> np.ndarray:
    """Timbre de metal/corneta cálido estilo cartoon militar (armónicos suaves + vibrato)."""
    vib = 1.0 + vibrato_depth * np.sin(2.0 * np.pi * vibrato_hz * t) * np.clip(t / 0.12, 0.0, 1.0)
    phase = 2.0 * np.pi * np.cumsum(freq * vib) / SR
    # Envolvente de brillo: ataque un poco más brillante
    bright = 0.55 + 0.45 * np.exp(-t / 0.14)
    y = (
        1.00 * np.sin(phase)
        + 0.72 * bright * np.sin(2.0 * phase + 0.2)
        + 0.48 * bright * np.sin(3.0 * phase + 0.4)
        + 0.26 * bright * np.sin(4.0 * phase + 0.1)
        + 0.14 * bright * np.sin(5.0 * phase)
        + 0.07 * bright * np.sin(6.0 * phase)
    )
    return _fft_filter(y, high_hz=4800.0, order=2.5)


def _bell_note(t: np.ndarray, freq: float) -> np.ndarray:
    """Campana de registro medio y armónicos cortos."""
    y = (
        1.00 * np.sin(2.0 * np.pi * freq * t) * np.exp(-t / 0.28)
        + 0.29 * np.sin(2.0 * np.pi * (freq * 2.0) * t) * np.exp(-t / 0.18)
        + 0.13 * np.sin(2.0 * np.pi * (freq * 2.756) * t) * np.exp(-t / 0.10)
        + 0.055 * np.sin(2.0 * np.pi * (freq * 4.07) * t) * np.exp(-t / 0.06)
    )
    return y


def _snare_hit(dur: float, seed: int, pitch: float = 195.0) -> np.ndarray:
    t = _time(dur)
    body = _chirp(t, pitch * 1.45, pitch * 0.85, 0.025) * _env_exp(t, 0.001, 0.045)
    wires = _bandpass(_noise(len(t), seed), 1600.0, 9500.0, 2.5) * _env_exp(t, 0.001, 0.085)
    crack = _bandpass(_noise(len(t), seed + 1), 3200.0, 11000.0, 2.0) * _env_exp(t, 0.0005, 0.012)
    return 0.65 * body + 0.85 * wires + 0.45 * crack


def _mix_at(dst: np.ndarray, src: np.ndarray, start_sec: float, gain: float = 1.0) -> None:
    i0 = int(round(start_sec * SR))
    if i0 >= len(dst):
        return
    i1 = min(len(dst), i0 + len(src))
    if i1 > i0:
        dst[i0:i1] += src[: i1 - i0] * gain


def _soft_clip(x: np.ndarray, drive: float = 1.35) -> np.ndarray:
    return np.tanh(x * drive) / math.tanh(drive)


def _master(x: np.ndarray, target_peak_db: float = -5.5, fade_in_ms: float = 1.5, fade_out_ms: float = 12.0) -> np.ndarray:
    """Elimina DC, limita suavemente, normaliza pico y aplica micro-fades sin clics."""
    y = np.asarray(x, dtype=np.float64)
    y = y - np.mean(y)
    # Limpieza subsónica
    y = _fft_filter(y, low_hz=28.0, order=2.0)
    peak = float(np.max(np.abs(y)))
    if peak < 1e-8:
        return np.zeros_like(y)
    y = y / peak
    # Tras la saturación, atenuar la presencia y eliminar armónicos agudos.
    y = _soft_clip(y, drive=0.85)
    y = 0.62 * y + 0.38 * _fft_filter(y, high_hz=2200.0, order=2.0)
    y = _fft_filter(y, high_hz=6100.0, order=6.0)
    y = y / (float(np.max(np.abs(y))) + 1e-9)
    y *= 10.0 ** (target_peak_db / 20.0)

    fi = min(len(y) // 4, int(SR * fade_in_ms / 1000.0))
    fo = min(len(y) // 2, int(SR * fade_out_ms / 1000.0))
    if fi > 1:
        y[:fi] *= np.linspace(0.0, 1.0, fi)
    if fo > 1:
        y[-fo:] *= np.linspace(1.0, 0.0, fo)
    return np.clip(y, -0.99, 0.99)


def _save_audio(stem: str, samples: np.ndarray, target_peak_db: float = -5.5, fade_in_ms: float = 1.0, fade_out_ms: float = 12.0) -> Path:
    SFX_DIR.mkdir(parents=True, exist_ok=True)
    y = _master(samples, target_peak_db=target_peak_db, fade_in_ms=fade_in_ms, fade_out_ms=fade_out_ms)
    pcm = (y * 32767.0).astype(np.int16)

    if FFMPEG:
        out_ogg = SFX_DIR / f"{stem}.ogg"
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
            tmp_wav = tf.name
        try:
            with wave.open(tmp_wav, "wb") as wf:
                wf.setnchannels(1)
                wf.setsampwidth(2)
                wf.setframerate(SR)
                wf.writeframes(pcm.tobytes())
            subprocess.run(
                [
                    FFMPEG,
                    "-y",
                    "-v",
                    "error",
                    "-i",
                    tmp_wav,
                    "-c:a",
                    "libvorbis",
                    "-q:a",
                    "5",
                    "-ar",
                    str(SR),
                    "-ac",
                    "1",
                    str(out_ogg),
                ],
                check=True,
            )
        finally:
            if os.path.exists(tmp_wav):
                os.remove(tmp_wav)
        return out_ogg

    out_wav = SFX_DIR / f"{stem}.wav"
    with wave.open(str(out_wav), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    return out_wav


# ---------------------------------------------------------------------------
# 1. ARMAS (cada arma con personalidad acústica inmediata y 2 variantes)
# ---------------------------------------------------------------------------

def gen_shot_pistola(variant: int) -> np.ndarray:
    t = _time(0.145)
    seed = 101 + variant * 17
    f_mul = 1.0 if variant == 0 else 1.055
    # Crack seco inicial
    crack = _bandpass(_noise(len(t), seed), 1400.0 * f_mul, 8200.0, 2.5) * _env_exp(t, 0.0006, 0.015)
    # Cuerpo pop-crack 9mm
    body = _chirp(t, 310.0 * f_mul, 88.0 * f_mul, 0.022) * _env_exp(t, 0.0008, 0.028)
    # Estallido medio de pólvora
    blast = _bandpass(_noise(len(t), seed + 1), 420.0, 3600.0, 2.0) * _env_exp(t, 0.001, 0.036)
    # Cola corta de corredera metálica
    slide = _bandpass(_noise(len(t), seed + 2), 3800.0, 7200.0, 3.0) * _env_exp(np.maximum(t - 0.028, 0.0), 0.001, 0.012) * (t >= 0.028)
    y = 0.56 * crack + 0.98 * body + 0.65 * blast + 0.22 * slide
    return _soft_clip(y, 1.55)


def gen_shot_subfusil(variant: int) -> np.ndarray:
    t = _time(0.095)
    seed = 201 + variant * 19
    f_mul = 1.0 if variant == 0 else 0.955
    # Subfusil: rapidísimo, más agudo, muy apretado para ráfagas limpias
    bolt = _chirp(t, 395.0 * f_mul, 128.0 * f_mul, 0.012) * _env_exp(t, 0.0004, 0.016)
    snap = _bandpass(_noise(len(t), seed), 2100.0, 9500.0, 2.5) * _env_exp(t, 0.0004, 0.013)
    pop = _bandpass(_noise(len(t), seed + 1), 650.0, 3200.0, 2.0) * _env_exp(t, 0.0008, 0.024)
    ping = np.sin(2.0 * np.pi * 2450.0 * f_mul * t) * _env_exp(t, 0.0005, 0.010)
    y = 0.51 * snap + 0.91 * bolt + 0.63 * pop + 0.08 * ping
    return _soft_clip(y, 1.65)


def gen_shot_fusil_asalto(variant: int) -> np.ndarray:
    t = _time(0.19)
    seed = 301 + variant * 23
    f_mul = 1.0 if variant == 0 else 0.96
    # Fusil: ladrido táctico con pegada en medios-graves + chasquido nítido
    punch = _chirp(t, 235.0 * f_mul, 62.0 * f_mul, 0.032) * _env_exp(t, 0.0008, 0.042)
    bark = _bandpass(_noise(len(t), seed), 320.0, 2600.0, 2.0) * _env_exp(t, 0.001, 0.052)
    crack = _bandpass(_noise(len(t), seed + 1), 1900.0, 9000.0, 2.5) * _env_exp(t, 0.0005, 0.018)
    tail = _bandpass(_noise(len(t), seed + 2), 240.0, 1400.0, 2.0) * _env_exp(t, 0.010, 0.068)
    y = 1.00 * punch + 0.92 * bark + 0.52 * crack + 0.30 * tail
    return _soft_clip(y, 1.75)


def gen_shot_escopeta(variant: int) -> np.ndarray:
    t = _time(0.36)
    seed = 401 + variant * 29
    f_mul = 1.0 if variant == 0 else 0.94
    # Escopeta: CAÑONAZO ancho y gordo + sutil chasquido de corredera al final
    sub = _chirp(t, 155.0 * f_mul, 38.0 * f_mul, 0.055) * _env_exp(t, 0.001, 0.095)
    boom = _bandpass(_noise(len(t), seed), 110.0, 1600.0, 2.0) * _env_exp(t, 0.0015, 0.095)
    spray = _bandpass(_noise(len(t), seed + 1), 1500.0, 8800.0, 2.0) * _env_exp(t, 0.0007, 0.048)
    tail = _bandpass(_noise(len(t), seed + 2), 180.0, 1100.0, 2.0) * _env_exp(t, 0.020, 0.11)
    y = 1.25 * sub + 1.15 * boom + 0.6 * spray + 0.35 * tail
    # Pequeño toque mecánico de acción al final
    t_p = _time(0.05)
    pump = _bandpass(_noise(len(t_p), seed + 3), 2400.0, 6800.0, 3.0) * _env_exp(t_p, 0.001, 0.014)
    _mix_at(y, pump, 0.21, 0.22)
    _mix_at(y, pump * 0.85, 0.265, 0.20)
    return _soft_clip(y, 1.85)


def gen_shot_ametralladora(variant: int) -> np.ndarray:
    t = _time(0.14)
    seed = 501 + variant * 31
    f_mul = 1.0 if variant == 0 else 1.04
    # Ametralladora pesada: golpe metálico profundo y rítmico, cola controlada para ráfagas
    thump = _chirp(t, 185.0 * f_mul, 54.0 * f_mul, 0.028) * _env_exp(t, 0.0007, 0.036)
    clank = _resonant_peak(_bandpass(_noise(len(t), seed), 700.0, 4800.0, 2.5), 1650.0 * f_mul, q=5.0, boost_db=5.0) * _env_exp(t, 0.0006, 0.025)
    blast = _bandpass(_noise(len(t), seed + 1), 220.0, 2200.0, 2.0) * _env_exp(t, 0.001, 0.042)
    y = 1.05 * thump + 0.85 * clank + 0.78 * blast
    return _soft_clip(y, 1.8)


def gen_shot_francotirador(variant: int) -> np.ndarray:
    t = _time(0.46)
    seed = 601 + variant * 37
    f_mul = 1.0 if variant == 0 else 0.97
    # Francotirador: chasquido breve + cañonazo seco + eco largo de campo
    whip = _bandpass(_noise(len(t), seed), 2600.0, 12000.0, 2.5) * _env_exp(t, 0.0003, 0.022)
    ring = _chirp(t, 1200.0 * f_mul, 240.0 * f_mul, 0.018) * _env_exp(t, 0.0004, 0.032)
    cannon = _chirp(t, 210.0 * f_mul, 44.0 * f_mul, 0.050) * _env_exp(t, 0.001, 0.088)
    blast = _bandpass(_noise(len(t), seed + 1), 350.0, 4200.0, 2.0) * _env_exp(t, 0.0008, 0.068)
    echo = _bandpass(_noise(len(t), seed + 2), 260.0, 1600.0, 2.5) * _env_exp(np.maximum(t - 0.055, 0.0), 0.015, 0.16) * (t >= 0.055)
    y = 0.65 * whip + 0.45 * ring + 1.10 * cannon + 0.85 * blast + 0.42 * echo
    return _soft_clip(y, 1.85)


def gen_shot_bazuca(variant: int) -> np.ndarray:
    t = _time(0.50)
    seed = 701 + variant * 41
    f_mul = 1.0 if variant == 0 else 0.94
    # Bazuca: "THOOMP" hueco de ignición + soplido turbo del cohete saliendo
    thoomp = _chirp(t, 165.0 * f_mul, 48.0 * f_mul, 0.075) * _env_exp(t, 0.004, 0.11)
    tube = np.sin(2.0 * np.pi * 118.0 * f_mul * t) * _env_exp(t, 0.005, 0.085)
    whoosh_raw = _noise(len(t), seed)
    whoosh_lo = _bandpass(whoosh_raw, 180.0, 1200.0, 2.0) * _env_ad(t, 0.025, 0.09, 0.16)
    whoosh_hi = _bandpass(_noise(len(t), seed + 1), 1400.0, 6200.0, 2.0) * _env_ad(t, 0.035, 0.06, 0.15)
    # Silbido ascendente sutil del propulsor
    jet = _chirp(t, 420.0 * f_mul, 820.0 * f_mul, 0.22) * _env_ad(t, 0.03, 0.05, 0.14)
    y = 1.15 * thoomp + 0.45 * tube + 0.95 * whoosh_lo + 0.38 * whoosh_hi + 0.16 * jet
    return _soft_clip(y, 1.55)


def gen_shot_lanzagranadas(variant: int) -> np.ndarray:
    t = _time(0.28)
    seed = 751 + variant * 13
    f_mul = 1.0 if variant == 0 else 1.06
    # Lanzagranadas: inconfundible "BLOOP / THUNK" hueco de tubo metálico
    bloop = _chirp(t, 240.0 * f_mul, 105.0 * f_mul, 0.048) * _env_exp(t, 0.002, 0.075)
    hollow = np.sin(2.0 * np.pi * 320.0 * f_mul * t) * _env_exp(t, 0.002, 0.050)
    puff = _bandpass(_noise(len(t), seed), 300.0, 2200.0, 2.0) * _env_exp(t, 0.002, 0.060)
    y = 1.15 * bloop + 0.42 * hollow + 0.55 * puff
    return _soft_clip(y, 1.45)


# ---------------------------------------------------------------------------
# 2. ACCIONES DE COMBATE (recarga, rebote/fallo, granada, muerte chibi)
# ---------------------------------------------------------------------------

def gen_reload(variant: int) -> np.ndarray:
    y = np.zeros(int(0.40 * SR), dtype=np.float64)
    seed = 801 + variant * 23
    f_mul = 1.0 if variant == 0 else 1.05

    def metal_click(dur: float, f1: float, f2: float, s: int) -> np.ndarray:
        tt = _time(dur)
        n = _bandpass(_noise(len(tt), s), 1800.0, 8000.0, 2.5) * _env_exp(tt, 0.0008, 0.016)
        ton = (np.sin(2.0 * np.pi * f1 * f_mul * tt) + 0.6 * np.sin(2.0 * np.pi * f2 * f_mul * tt)) * _env_exp(tt, 0.0005, 0.022)
        return 0.7 * n + 0.5 * ton

    # 1) Sale cargador (clic suave)
    _mix_at(y, metal_click(0.06, 1350.0, 2900.0, seed), 0.00, 0.65)
    # 2) Entra cargador (golpe firme)
    tt2 = _time(0.08)
    slap = _chirp(tt2, 260.0, 110.0, 0.015) * _env_exp(tt2, 0.001, 0.025) + metal_click(0.08, 1700.0, 3600.0, seed + 1) * 0.7
    _mix_at(y, slap, 0.11, 0.95)
    # 3) Corredera / cerrojo "chk-chak!"
    _mix_at(y, metal_click(0.07, 2400.0, 4800.0, seed + 2), 0.23, 0.85)
    _mix_at(y, metal_click(0.08, 2100.0, 4100.0, seed + 3), 0.295, 1.0)
    return y


def gen_bullet_miss(variant: int) -> np.ndarray:
    # Ricochet caricaturesco clásico: ping metálico + silbido curvo "pew-zing!"
    t = _time(0.24)
    seed = 901 + variant * 31
    presets = [
        (1480.0, 510.0, 950.0),
        (1190.0, 1700.0, 570.0),
        (1650.0, 620.0, 1130.0),
    ]
    f0, fmid, f1 = presets[variant % 3]
    # Curva parabólica de frecuencia
    u = t / t[-1]
    inst_f = (1 - u) ** 2 * f0 + 2 * (1 - u) * u * fmid + u ** 2 * f1
    phase = 2.0 * np.pi * np.cumsum(inst_f) / SR
    zing = (np.sin(phase) + 0.12 * np.sin(2.0 * phase)) * _env_exp(t, 0.005, 0.05)
    ping = _bandpass(_noise(len(t), seed), 2600.0, 7800.0, 3.0) * _env_exp(t, 0.0005, 0.014)
    y = 0.65 * zing + 0.24 * ping
    return _fft_filter(y, high_hz=8500.0, order=2.0)


def gen_grenade_throw(variant: int) -> np.ndarray:
    y = np.zeros(int(0.27 * SR), dtype=np.float64)
    seed = 951 + variant * 19
    f_mul = 1.0 if variant == 0 else 1.07
    # Tironcito de anilla metálica
    tp = _time(0.06)
    pin = (np.sin(2.0 * np.pi * 3400.0 * f_mul * tp) + 0.5 * np.sin(2.0 * np.pi * 5100.0 * f_mul * tp)) * _env_exp(tp, 0.0008, 0.018)
    _mix_at(y, pin, 0.0, 0.50)
    # Silbido de lanzamiento en arco
    tw = _time(0.22)
    env = np.sin(np.pi * np.clip(tw / 0.20, 0.0, 1.0)) ** 1.6
    whoosh = _bandpass(_noise(len(tw), seed), 480.0 * f_mul, 2400.0 * f_mul, 2.2) * env
    spin = _chirp(tw, 620.0 * f_mul, 290.0 * f_mul, 0.12) * env * 0.25
    _mix_at(y, whoosh + spin, 0.04, 0.95)
    return y


def gen_troop_die(variant: int) -> np.ndarray:
    # Caída expresiva chibi/cartoon: golpe seco blando + pequeño "oof/oh" descendente simpático
    t = _time(0.32)
    seed = 1001 + variant * 29
    f_bases = [410.0, 355.0, 465.0]
    f0 = f_bases[variant % 3]
    # Vocalización caricaturesca filtrada por formantes suaves
    f_inst = f0 * np.exp(-t / 0.16) + 125.0
    phase = 2.0 * np.pi * np.cumsum(f_inst) / SR
    voice_raw = (
        0.9 * np.sin(phase)
        + 0.55 * np.sin(2.0 * phase)
        + 0.30 * np.sin(3.0 * phase)
        + 0.15 * np.sin(4.0 * phase)
    )
    voice = _resonant_peak(_fft_filter(voice_raw, low_hz=150.0, high_hz=1600.0, order=2.5), 780.0, q=2.5, boost_db=5.0)
    voice *= _env_ad(t, 0.008, 0.05, 0.095)
    # Golpecito acolchado de caída al suelo
    td = _time(0.14)
    thud = _chirp(td, 145.0, 52.0, 0.030) * _env_exp(td, 0.002, 0.042)
    dust = _bandpass(_noise(len(td), seed), 220.0, 1400.0, 2.0) * _env_exp(td, 0.003, 0.035)
    y = voice * 0.85
    _mix_at(y, thud * 0.75 + dust * 0.35, 0.11, 1.0)
    return y


# ---------------------------------------------------------------------------
# 3. ECONOMÍA, UI ESPECIAL, CRT, RADAR Y RULETA
# ---------------------------------------------------------------------------

def gen_panel(opening: bool) -> np.ndarray:
    """Deslizamiento corto con un golpe de madera al encajar el panel."""
    t = _time(0.17)
    f0, f1 = (210.0, 355.0) if opening else (315.0, 165.0)
    slide = _bandpass(_noise(len(t), 1720 + int(opening)), 250.0, 1800.0)
    slide *= _env_exp(t, 0.019, 0.047)
    knock = _chirp(t, f0, f1, 0.024) * _env_exp(t, 0.003, 0.032)
    _mix_at(slide, knock, 0.008 if opening else 0.065, 0.46)
    return slide


def gen_coin(variant: int) -> np.ndarray:
    t = _time(0.42)
    # Clásico "bling!" de dos notas brillantes (B4 -> E5 o C5 -> G5)
    n1, n2 = (493.88, 659.25) if variant == 0 else (523.25, 783.99)
    y = np.zeros_like(t)
    t1 = _time(0.14)
    t2 = _time(0.34)
    _mix_at(y, _bell_note(t1, n1), 0.0, 0.72)
    _mix_at(y, _bell_note(t2, n2), 0.068, 1.0)
    return y


def gen_coin_fly(variant: int) -> np.ndarray:
    # Monedas volando al monedero: tintineo muy corto y aéreo en 3 alturas musicales
    freqs = [659.25, 783.99, 880.0]
    t = _time(0.16)
    y = _bell_note(t, freqs[variant % 3]) * _env_exp(t, 0.001, 0.065)
    return y


def gen_shop_buy() -> np.ndarray:
    y = np.zeros(int(0.48 * SR), dtype=np.float64)
    # Clic mecánico de caja + doble campana metálica de compra confirmada
    tc = _time(0.05)
    clack = _bandpass(_noise(len(tc), 1201), 1600.0, 6200.0, 2.5) * _env_exp(tc, 0.001, 0.015)
    _mix_at(y, clack, 0.0, 0.45)
    _mix_at(y, _bell_note(_time(0.22), 587.33), 0.03, 0.78)   # D5
    _mix_at(y, _bell_note(_time(0.36), 880.00), 0.11, 1.00)   # A5
    _mix_at(y, _bell_note(_time(0.32), 1174.66), 0.125, 0.28)  # D6
    return y


def gen_level_up() -> np.ndarray:
    # Ascenso alegre de ascenso militar: redoble mínimo + arpegio brillante C5-E5-G5-C6
    y = np.zeros(int(0.95 * SR), dtype=np.float64)
    _mix_at(y, _snare_hit(0.10, 1301, 220.0), 0.00, 0.35)
    _mix_at(y, _snare_hit(0.10, 1302, 230.0), 0.055, 0.45)
    notes = [
        (0.08, 523.25, 0.16, 0.75),  # C5
        (0.19, 659.25, 0.16, 0.80),  # E5
        (0.30, 783.99, 0.18, 0.88),  # G5
        (0.42, 1046.50, 0.48, 1.00), # C6
    ]
    for st, fq, dur, g in notes:
        tt = _time(dur)
        note = (_brass_note(tt, fq) * 0.65 + _bell_note(tt, fq) * 0.32) * _env_ad(tt, 0.010, dur * 0.35, dur * 0.42)
        _mix_at(y, note, st, g)
    # Armonía cálida en el acorde final
    tc = _time(0.46)
    chord = (_brass_note(tc, 523.25) * 0.4 + _brass_note(tc, 659.25) * 0.38 + _brass_note(tc, 783.99) * 0.38) * _env_ad(tc, 0.015, 0.18, 0.18)
    _mix_at(y, chord, 0.42, 0.70)
    return y


def gen_roulette_stop() -> np.ndarray:
    y = np.zeros(int(0.46 * SR), dtype=np.float64)
    # Golpe de tope mecánico + acorde corto de confirmación
    t0 = _time(0.09)
    lock = _chirp(t0, 290.0, 95.0, 0.022) * _env_exp(t0, 0.001, 0.032) + _bandpass(_noise(len(t0), 1401), 1500.0, 5800.0, 2.5) * _env_exp(t0, 0.0008, 0.016) * 0.5
    _mix_at(y, lock, 0.0, 0.85)
    t1 = _time(0.36)
    chime = (_bell_note(t1, 783.99) * 0.6 + _bell_note(t1, 1046.50) * 0.85 + _bell_note(t1, 1567.98) * 0.45)
    _mix_at(y, chime, 0.045, 0.90)
    return y


def gen_crt_power_on() -> np.ndarray:
    # Encendido auténtico de terminal CRT: interruptor -> golpe degauss -> silbido flyback -> pitido OK
    y = np.zeros(int(0.82 * SR), dtype=np.float64)
    # 1) Clic de botón grueso
    tc = _time(0.05)
    sw = _bandpass(_noise(len(tc), 1501), 1200.0, 5600.0, 2.5) * _env_exp(tc, 0.0008, 0.012) + _chirp(tc, 420.0, 140.0, 0.01) * _env_exp(tc, 0.001, 0.018) * 0.6
    _mix_at(y, sw, 0.0, 0.85)
    # 2) Degauss thump + zumbido 60/120Hz que decae
    td = _time(0.45)
    degauss = (
        np.sin(2.0 * np.pi * 60.0 * td) * 0.75
        + np.sin(2.0 * np.pi * 120.0 * td) * 0.45
        + np.sin(2.0 * np.pi * 180.0 * td) * 0.22
    ) * _env_exp(td, 0.012, 0.14)
    _mix_at(y, degauss, 0.025, 0.90)
    # 3) Carga estática y barrido de tubo (sutil, sin ser estridente)
    tf = _time(0.55)
    fly_f = 900.0 + (2800.0 - 900.0) * (1.0 - np.exp(-tf / 0.18))
    fly = np.sin(2.0 * np.pi * np.cumsum(fly_f) / SR) * _env_ad(tf, 0.04, 0.12, 0.16)
    crackle = _bandpass(_noise(len(tf), 1502), 3000.0, 9000.0, 2.0) * _env_ad(tf, 0.02, 0.05, 0.08) * 0.22
    _mix_at(y, fly * 0.08 + crackle, 0.05, 1.0)
    # 4) Doble bip verde de terminal listo
    tb = _time(0.14)
    beep1 = np.sin(2.0 * np.pi * 880.0 * tb) * _env_ad(tb, 0.004, 0.035, 0.03)
    beep2 = np.sin(2.0 * np.pi * 1320.0 * tb) * _env_ad(tb, 0.004, 0.055, 0.045)
    _mix_at(y, beep1, 0.48, 0.42)
    _mix_at(y, beep2, 0.56, 0.52)
    return y


def gen_radar_ping() -> np.ndarray:
    # Ping suave y cálido de radar del Radioperador (no molesta al repetirse cada ~2.6s)
    t = _time(0.58)
    # Tono puro 740 Hz con un ligerísimo 2º armónico y eco suave
    p1 = (np.sin(2.0 * np.pi * 740.0 * t) + 0.12 * np.sin(2.0 * np.pi * 1480.0 * t)) * _env_exp(t, 0.008, 0.14)
    p2 = np.sin(2.0 * np.pi * 740.0 * t) * _env_exp(np.maximum(t - 0.18, 0.0), 0.012, 0.15) * (t >= 0.18)
    # Toque muy leve de barrido de aire
    air = _bandpass(_noise(len(t), 1601), 900.0, 1800.0, 3.0) * _env_exp(t, 0.015, 0.06) * 0.06
    return 0.85 * p1 + 0.28 * p2 + air


# ---------------------------------------------------------------------------
# 4. FANFARRIAS DE COMBATE (inicio/corneta, victoria, derrota, jefe)
# ---------------------------------------------------------------------------

def gen_battle_start() -> np.ndarray:
    # ¡A LA CARGA! Silbato corto de sargento + toque de corneta militar alegre (G4-C5-E5-G5!)
    y = np.zeros(int(1.22 * SR), dtype=np.float64)
    # Silbato con bolita (trino de amplitud/frecuencia a 34 Hz)
    tw = _time(0.26)
    trill = 1.0 + 0.032 * np.sin(2.0 * np.pi * 34.0 * tw)
    wh_phase = 2.0 * np.pi * np.cumsum(2720.0 * trill) / SR
    whistle = (np.sin(wh_phase) + 0.22 * np.sin(2.0 * wh_phase)) * (0.78 + 0.22 * np.sin(2.0 * np.pi * 34.0 * tw))
    whistle += _bandpass(_noise(len(tw), 1701), 2200.0, 4800.0, 2.5) * 0.18
    whistle *= _env_ad(tw, 0.015, 0.17, 0.045)
    _mix_at(y, whistle, 0.00, 0.42)

    # Redoble marcial breve
    for idx, t_hit in enumerate([0.22, 0.275, 0.33, 0.385]):
        _mix_at(y, _snare_hit(0.11, 1710 + idx, 210.0), t_hit, 0.42 + 0.08 * idx)

    # Corneta de carga: G4 - C5 - E5 - G5!
    bugle = [
        (0.28, 392.00, 0.14, 0.78),  # G4
        (0.41, 523.25, 0.14, 0.84),  # C5
        (0.54, 659.25, 0.14, 0.90),  # E5
        (0.67, 783.99, 0.48, 1.00),  # G5 (sostenida)
    ]
    for st, fq, dur, g in bugle:
        tt = _time(dur)
        note = _brass_note(tt, fq, vibrato_hz=6.0, vibrato_depth=0.005) * _env_ad(tt, 0.014, dur * 0.55, dur * 0.28)
        _mix_at(y, note, st, g)
    _mix_at(y, _snare_hit(0.18, 1720, 195.0), 0.67, 0.75)
    return y


def gen_victory() -> np.ndarray:
    # Fanfarria triunfal caricaturesca militar (Do mayor con caja, corneta y tuba)
    y = np.zeros(int(1.95 * SR), dtype=np.float64)
    # Redoble de entrada
    for i in range(5):
        _mix_at(y, _snare_hit(0.09, 1800 + i, 215.0), 0.02 + i * 0.045, 0.35 + i * 0.07)

    melody = [
        (0.24, 523.25, 0.14, 0.85),  # C5
        (0.38, 659.25, 0.14, 0.88),  # E5
        (0.52, 783.99, 0.24, 0.94),  # G5
        (0.76, 659.25, 0.14, 0.86),  # E5
        (0.90, 783.99, 0.18, 0.92),  # G5
        (1.08, 1046.50, 0.78, 1.00), # C6!
    ]
    for st, fq, dur, g in melody:
        tt = _time(dur)
        note = _brass_note(tt, fq, vibrato_hz=5.8, vibrato_depth=0.005) * _env_ad(tt, 0.012, dur * 0.55, dur * 0.30)
        _mix_at(y, note, st, g)

    # Armonía y tuba en el golpe final
    tf = _time(0.80)
    env_f = _env_ad(tf, 0.018, 0.42, 0.24)
    harmony = (
        _brass_note(tf, 523.25) * 0.48
        + _brass_note(tf, 659.25) * 0.45
        + _brass_note(tf, 783.99) * 0.48
        + _brass_note(tf, 130.81, vibrato_depth=0.001) * 0.65  # Tuba C3
    ) * env_f
    _mix_at(y, harmony, 1.08, 0.75)

    # Platillo brillante en el remate final
    tc = _time(0.72)
    cym = _bandpass(_noise(len(tc), 1850), 3600.0, 11500.0, 2.0) * _env_exp(tc, 0.005, 0.26)
    _mix_at(y, cym, 1.08, 0.38)
    _mix_at(y, _snare_hit(0.18, 1851, 195.0), 1.08, 0.68)
    return y


def gen_defeat() -> np.ndarray:
    # Derrota militar caricaturesca (metales descendentes con "wah-wah" suave + bombo apagado)
    y = np.zeros(int(1.70 * SR), dtype=np.float64)
    steps = [
        (0.04, 392.00, 385.00, 0.28, 0.85),  # G4
        (0.34, 369.99, 362.00, 0.28, 0.82),  # F#4
        (0.64, 349.23, 340.00, 0.28, 0.80),  # F4
        (0.94, 329.63, 278.00, 0.68, 0.90),  # E4 -> caída triste caricaturesca
    ]
    for st, f0, f1, dur, g in steps:
        tt = _time(dur)
        # Vibrato lento descendente en la última nota
        u = tt / dur
        f_curve = f0 + (f1 - f0) * (u ** 1.7)
        vib = 1.0 + 0.012 * np.sin(2.0 * np.pi * 5.2 * tt) * np.clip(tt / 0.15, 0.0, 1.0)
        ph = 2.0 * np.pi * np.cumsum(f_curve * vib) / SR
        brass = (
            1.0 * np.sin(ph)
            + 0.62 * np.sin(2.0 * ph)
            + 0.34 * np.sin(3.0 * ph)
            + 0.16 * np.sin(4.0 * ph)
        )
        # Filtro apagado tipo sordina
        brass = _fft_filter(brass, low_hz=120.0, high_hz=1900.0, order=2.5)
        brass *= _env_ad(tt, 0.025, dur * 0.45, dur * 0.35)
        _mix_at(y, brass, st, g)

    # Bombo grave apagado al final
    tb = _time(0.42)
    drum = _chirp(tb, 115.0, 48.0, 0.08) * _env_exp(tb, 0.004, 0.15)
    _mix_at(y, drum, 0.94, 0.62)
    return y


def gen_boss_appear() -> np.ndarray:
    # Entrada de Jefe: timbal profundo + cuerno de guerra grave en quinta (D2+A2+D3) + aguijón metálico
    y = np.zeros(int(1.85 * SR), dtype=np.float64)
    # Redoble creciente de timbal/tambor de guerra
    for i, t_hit in enumerate([0.00, 0.12, 0.22, 0.30, 0.37, 0.43]):
        td = _time(0.28)
        timp = _chirp(td, 130.0, 62.0, 0.05) * _env_exp(td, 0.003, 0.11) + _bandpass(_noise(len(td), 1900 + i), 150.0, 900.0, 2.0) * _env_exp(td, 0.002, 0.04) * 0.35
        _mix_at(y, timp, t_hit, 0.38 + i * 0.10)

    # Cuerno de guerra imponente
    th = _time(1.30)
    env_h = _env_ad(th, 0.06, 0.58, 0.45)
    horn = (
        _brass_note(th, 73.42, vibrato_hz=3.5, vibrato_depth=0.003) * 0.85   # D2
        + _brass_note(th, 110.00, vibrato_hz=3.8, vibrato_depth=0.003) * 0.72 # A2
        + _brass_note(th, 146.83, vibrato_hz=4.2, vibrato_depth=0.004) * 0.80 # D3
        + _brass_note(th, 174.61, vibrato_hz=4.5, vibrato_depth=0.004) * 0.36 # F3 (menor!)
    )
    horn = _soft_clip(horn * 0.65, 1.55) * env_h
    _mix_at(y, horn, 0.46, 0.95)

    # Impacto grave + golpe metálico dramático al entrar el cuerno
    ti = _time(0.70)
    impact = _chirp(ti, 140.0, 36.0, 0.09) * _env_exp(ti, 0.002, 0.22)
    gong = (np.sin(2.0 * np.pi * 293.66 * ti) + 0.5 * np.sin(2.0 * np.pi * 438.0 * ti) + 0.3 * np.sin(2.0 * np.pi * 612.0 * ti)) * _env_exp(ti, 0.002, 0.28)
    _mix_at(y, impact * 0.95 + gong * 0.35, 0.46, 0.95)
    return y


def main() -> None:
    print(f"Generando SFX sintéticos en {SFX_DIR} (encoder: {'ffmpeg/libvorbis' if FFMPEG else 'wav fallback'})")
    jobs: list[tuple[str, np.ndarray, float]] = [
        # Armas con margen para los picos entre muestras al decodificar Vorbis
        ("shot_pistola_01", gen_shot_pistola(0), -5.5),
        ("shot_pistola_02", gen_shot_pistola(1), -5.5),
        ("shot_subfusil_01", gen_shot_subfusil(0), -5.5),
        ("shot_subfusil_02", gen_shot_subfusil(1), -5.5),
        ("shot_fusil_asalto_01", gen_shot_fusil_asalto(0), -5.5),
        ("shot_fusil_asalto_02", gen_shot_fusil_asalto(1), -5.5),
        ("shot_escopeta_01", gen_shot_escopeta(0), -5.5),
        ("shot_escopeta_02", gen_shot_escopeta(1), -5.5),
        ("shot_ametralladora_01", gen_shot_ametralladora(0), -5.5),
        ("shot_ametralladora_02", gen_shot_ametralladora(1), -5.5),
        ("shot_francotirador_01", gen_shot_francotirador(0), -5.5),
        ("shot_francotirador_02", gen_shot_francotirador(1), -5.5),
        ("shot_bazuca_01", gen_shot_bazuca(0), -5.5),
        ("shot_bazuca_02", gen_shot_bazuca(1), -5.5),
        ("shot_lanzagranadas_01", gen_shot_lanzagranadas(0), -5.5),
        ("shot_lanzagranadas_02", gen_shot_lanzagranadas(1), -5.5),
        # Acciones de combate
        ("reload_01", gen_reload(0), -5.5),
        ("reload_02", gen_reload(1), -5.5),
        ("bullet_miss_01", gen_bullet_miss(0), -7.0),
        ("bullet_miss_02", gen_bullet_miss(1), -7.0),
        ("bullet_miss_03", gen_bullet_miss(2), -7.0),
        ("grenade_throw_01", gen_grenade_throw(0), -5.5),
        ("grenade_throw_02", gen_grenade_throw(1), -5.5),
        ("troop_die_01", gen_troop_die(0), -5.5),
        ("troop_die_02", gen_troop_die(1), -5.5),
        ("troop_die_03", gen_troop_die(2), -5.5),
        # Economía, UI especial, CRT, radar y ruleta
        ("ui_open", gen_panel(True), -7.0),
        ("ui_close", gen_panel(False), -7.0),
        ("coin_01", gen_coin(0), -7.0),
        ("coin_02", gen_coin(1), -7.0),
        ("coin_fly_01", gen_coin_fly(0), -7.0),
        ("coin_fly_02", gen_coin_fly(1), -7.0),
        ("coin_fly_03", gen_coin_fly(2), -7.0),
        ("shop_buy", gen_shop_buy(), -7.0),
        ("level_up", gen_level_up(), -5.5),
        ("roulette_stop", gen_roulette_stop(), -5.5),
        ("crt_power_on", gen_crt_power_on(), -5.5),
        ("radar_ping", gen_radar_ping(), -7.5),
        # Fanfarrias y eventos de batalla
        ("battle_start", gen_battle_start(), -5.5),
        ("victory", gen_victory(), -5.5),
        ("defeat", gen_defeat(), -5.5),
        ("boss_appear", gen_boss_appear(), -5.5),
    ]

    for stem, sig, pk_db in jobs:
        out = _save_audio(stem, sig, target_peak_db=pk_db)
        print(f"  OK {out.name:28s} ({out.stat().st_size / 1024:5.1f} KB)")
    print(f"Total generados: {len(jobs)} archivos.")


if __name__ == "__main__":
    main()
