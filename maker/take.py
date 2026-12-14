# take.py SCRIPT OUT.wav VOICE SPEED  (copy of /tmp/tts/take.py with voice/speed args)
import sys, numpy as np, soundfile as sf
from kokoro_onnx import Kokoro
k = Kokoro("/tmp/kkm/kokoro-v1.0.onnx", "/tmp/kkm/voices-v1.0.bin")
voice, speed = sys.argv[3], float(sys.argv[4])
lines = [l.strip() for l in open(sys.argv[1]) if l.strip() and not l.startswith("#")]
out = []; sr = 24000
for l in lines:
    a, sr = k.create(l, voice=voice, speed=speed, lang="en-us")
    out += [a, np.zeros(int(sr*0.25), dtype=a.dtype)]
sf.write(sys.argv[2], np.concatenate(out), sr)
