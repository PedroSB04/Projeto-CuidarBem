"""Gera o sinal original de teste, sem downloads ou dados de saude."""
from pathlib import Path
import math
import struct
import wave

ROOT = Path(__file__).resolve().parent.parent
RATE = 22050
samples = []
for index in range(RATE):
    time = index / RATE
    active = time < 0.35 or 0.55 <= time < 0.9
    phase = time % 0.55
    envelope = min(1.0, phase / 0.02, max(0.0, (0.35 - phase) / 0.03)) if active else 0.0
    samples.append(struct.pack('<h', int(8500 * max(0, envelope) * math.sin(2 * math.pi * 660 * time))))
audio = b''.join(samples)
for relative in (
    'probes/platform_probe/assets/alert.wav',
    'probes/platform_probe/android/app/src/main/res/raw/cuidarbem_alert.wav',
):
    target = ROOT / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(target), 'wb') as sound:
        sound.setnchannels(1)
        sound.setsampwidth(2)
        sound.setframerate(RATE)
        sound.writeframes(audio)
    print(relative)
