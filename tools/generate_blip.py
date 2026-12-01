#!/usr/bin/env python3
"""Generate suara "blip" ketik (orisinal) ke Pomopet/Resources/Sounds/blip.wav."""
import math
import os
import struct
import wave

RATE = 22050
DURATION = 0.035
FREQ = 880

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
path = os.path.join(root, "Pomopet", "Resources", "Sounds", "blip.wav")
frames = int(RATE * DURATION)
with wave.open(path, "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    data = bytearray()
    for i in range(frames):
        t = i / RATE
        env = min(1.0, i / 40) * (1 - i / frames) ** 2   # attack cepat, decay halus
        square = 1.0 if math.sin(2 * math.pi * FREQ * t) >= 0 else -1.0
        tri = 2 / math.pi * math.asin(math.sin(2 * math.pi * FREQ * 2 * t))
        sample = (0.6 * square + 0.4 * tri) * env * 0.35
        data += struct.pack("<h", int(sample * 32767))
    w.writeframes(bytes(data))
print(f"blip: {path} ({frames} frame)")
