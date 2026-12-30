#!/usr/bin/env python3
"""Sons do corvo e do cervo por sintese propria (sem samples).

Licenca: CC0 1.0 declarada pelo autor desta sintese (dominio
publico), mesmo padrao do balido da ovelha (2026-12-30).
5 eventos x 3 takes, WAV16 mono 44,1 kHz, pico -2 dB, < 2 s,
gravados como .b64.txt em audio/animais/ (padrao do projeto
para push/CI e include_filter do Android). A variacao de
pitch 0,92-1,08 e volume +-1,5 dB fica no AudioEventSystem
(scripts/audio_lume.gd). Nenhum arquivo externo foi usado.

Modelos:
- Corvo (grasnido): pilha harmonica tipo serra com formantes
  ~1100/2300 Hz, aspereza por AM ~55 Hz e sopro ruidoso;
  pouso = 1 silaba curta, alimentado = 2 notas macias e mais
  graves, alerta = 2 silabas fortes e agudas.
- Cervo (bramido): f0 grave 170->115 Hz com vibrato, formantes
  ~450/900 Hz e sopro; alerta = bramido medio, fuga = latido/
  bufo curto e mais agudo com ataque seco.
"""
import base64, io, json, math, os, wave
import numpy as np

BASE = os.path.dirname(os.path.abspath(__file__))
DESTINO = os.path.join(BASE, '..', 'audio', 'animais')
SR = 44100


def _pilha(f0, formantes, n_harm, queda=1.0):
    """Pilha harmonica com fase acumulada de f0(t)."""
    fase = 2 * np.pi * np.cumsum(f0) / SR
    sinal = np.zeros_like(f0)
    f0m = float(np.mean(f0))
    for h in range(1, n_harm + 1):
        fh = h * f0m
        peso = sum(a * math.exp(-((fh - fc) / larg) ** 2)
                   for fc, larg, a in formantes)
        peso += 0.30 / (h ** queda)
        sinal += peso * np.sin(h * fase + 0.12 * h)
    return sinal


def _ruido(rng, n, suaviza):
    x = rng.standard_normal(n)
    if suaviza > 1:
        x = np.convolve(x, np.ones(suaviza) / suaviza, mode='same')
    return x


def _env(t, dur, ataque, queda):
    return (np.minimum(1.0, t / ataque)
            * np.minimum(1.0, (dur - t) / queda)) ** 0.85


def _silaba_corvo(f0a, f0b, dur, aspereza_hz, ruido_amp, seed):
    rng = np.random.default_rng(seed)
    t = np.arange(int(SR * dur)) / SR
    f0 = f0a + (f0b - f0a) * (t / dur) ** 1.15
    f0 *= 1.0 + 0.012 * np.sin(2 * np.pi * 31 * t)  # rouquidao
    sinal = _pilha(f0, [(1100, 520, 1.0), (2300, 700, 0.55)], 12)
    am = 0.62 + 0.38 * np.sin(2 * np.pi * aspereza_hz * t)
    sinal *= am
    # sopro aspero: ruido diferenciado (passa-altas simples)
    sopro = np.diff(_ruido(rng, len(t) + 1, 3))
    sinal += ruido_amp * sopro * am
    return sinal * _env(t, dur, 0.018, 0.10)


def corvo(silabas, seed):
    """silabas: [(f0a, f0b, dur, aspereza, ruido, pausa_antes)]"""
    partes = []
    for i, (a, b, dur, asp, rui, pausa) in enumerate(silabas):
        if pausa > 0:
            partes.append(np.zeros(int(SR * pausa)))
        partes.append(_silaba_corvo(a, b, dur, asp, rui, seed + i))
    return np.concatenate(partes)


def cervo(f0a, f0b, dur, ruido_amp, ataque, seed):
    rng = np.random.default_rng(seed)
    t = np.arange(int(SR * dur)) / SR
    f0 = f0a + (f0b - f0a) * (t / dur) ** 1.3
    f0 *= 1.0 + 0.02 * np.sin(2 * np.pi * 5.2 * t)  # vibrato
    sinal = _pilha(f0, [(450, 240, 1.0), (900, 380, 0.6),
                        (1500, 500, 0.25)], 14, queda=1.25)
    trem = 0.82 + 0.18 * np.sin(2 * np.pi * 11 * t)
    sinal *= trem
    sopro = _ruido(rng, len(t), 40)  # sopro grave
    sinal += ruido_amp * sopro * trem
    return sinal * _env(t, dur, ataque, 0.28)


TAKES = [
    # corvo_pouso: grasnido curto ao pousar perto do Nino
    ('corvo_pouso_1', lambda s: corvo([(660, 500, 0.38, 55, 0.35, 0)], s)),
    ('corvo_pouso_2', lambda s: corvo([(720, 545, 0.33, 60, 0.32, 0)], s)),
    ('corvo_pouso_3', lambda s: corvo([(600, 470, 0.44, 50, 0.38, 0)], s)),
    # corvo_alimentado: duas notas macias, graves, sem aspereza
    ('corvo_alimentado_1', lambda s: corvo(
        [(520, 445, 0.24, 34, 0.14, 0), (485, 410, 0.30, 32, 0.13, 0.07)], s)),
    ('corvo_alimentado_2', lambda s: corvo(
        [(555, 470, 0.21, 36, 0.15, 0), (510, 430, 0.27, 33, 0.14, 0.06)], s)),
    ('corvo_alimentado_3', lambda s: corvo(
        [(490, 420, 0.27, 31, 0.12, 0), (460, 395, 0.33, 30, 0.12, 0.08)], s)),
    # corvo_alerta: duas silabas fortes e agudas
    ('corvo_alerta_1', lambda s: corvo(
        [(780, 610, 0.30, 64, 0.45, 0), (830, 640, 0.36, 66, 0.46, 0.09)], s)),
    ('corvo_alerta_2', lambda s: corvo(
        [(840, 660, 0.27, 68, 0.47, 0), (795, 620, 0.33, 63, 0.44, 0.08)], s)),
    ('corvo_alerta_3', lambda s: corvo(
        [(740, 585, 0.34, 60, 0.43, 0), (800, 625, 0.38, 65, 0.45, 0.10)], s)),
    # cervo_alerta: bramido medio ao detectar o Nino
    ('cervo_alerta_1', lambda s: cervo(172, 122, 1.05, 0.16, 0.14, s)),
    ('cervo_alerta_2', lambda s: cervo(186, 130, 0.92, 0.15, 0.12, s)),
    ('cervo_alerta_3', lambda s: cervo(160, 114, 1.18, 0.17, 0.16, s)),
    # cervo_fuga: bufo/latido curto e seco ao fugir
    ('cervo_fuga_1', lambda s: cervo(268, 185, 0.52, 0.42, 0.03, s)),
    ('cervo_fuga_2', lambda s: cervo(292, 198, 0.46, 0.45, 0.025, s)),
    ('cervo_fuga_3', lambda s: cervo(248, 172, 0.58, 0.40, 0.035, s)),
]


def salvar(nome, sinal):
    sinal = sinal * (10 ** (-2 / 20)) / np.max(np.abs(sinal))
    pcm = np.clip(sinal * 32767, -32768, 32767).astype('<i2')
    buf = io.BytesIO()
    with wave.open(buf, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    os.makedirs(DESTINO, exist_ok=True)
    caminho = os.path.join(DESTINO, nome + '.wav.b64.txt')
    with open(caminho, 'w') as f:
        f.write(base64.encodebytes(buf.getvalue()).decode())
    return {'arquivo': nome + '.wav',
            'duracao_s': round(len(sinal) / SR, 3),
            'pico_db': round(20 * math.log10(np.max(np.abs(sinal))), 2),
            'formato': 'WAV16 mono 44100 Hz',
            'b64_bytes': os.path.getsize(caminho)}


if __name__ == '__main__':
    rel = [salvar(n, fn(i + 101)) for i, (n, fn) in enumerate(TAKES)]
    print(json.dumps(
        {'licenca': 'CC0 1.0 (sintese propria, sem samples)',
         'pitch_variacao': 'AudioEventSystem 0.92-1.08, volume +-1.5 dB',
         'takes': rel}, indent=1, ensure_ascii=False))
