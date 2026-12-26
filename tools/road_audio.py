"""Deterministic, seamless tyre foley. Generated only during local conversion."""
from io import BytesIO
from math import exp, sin, sqrt, tanh, tau
from random import Random
import struct
import wave

RATE = 22050
MATERIALS = ("mud", "sand", "snow", "grass", "water", "ice")


def roll(material):
    """Layer filtered tyre noise, grains and short resonances on a circular buffer."""
    rng = Random("Vollquer/" + material)
    count = 3*RATE
    samples = [0.0]*count
    # Cutoffs, noise floor, events per second and grain length in milliseconds.
    low, high, floor, density, duration = {
        "mud": (65, 570, 0.9, 17, 74),
        "sand": (800, 5700, 0.35, 560, 4),
        "snow": (180, 1750, 0.6, 105, 18),
        "grass": (330, 2700, 0.75, 38, 38),
        "water": (450, 7100, 0.52, 94, 24),
        "ice": (1600, 4600, 0.85, 8, 35),
    }[material]
    fast = 1-exp(-tau*high/RATE)
    slow = 1-exp(-tau*low/RATE)
    a = b = 0.0
    noise = [rng.uniform(-1, 1) for _ in samples]
    # Warm up both filters with the tail so the loop has no abrupt edge.
    for i in range(-1024, count):
        a += fast*(noise[i]-a)
        b += slow*(noise[i]-b)
        if i >= 0:
            samples[i] = floor*(a-b)
    for _ in range(3*density):
        start = rng.randrange(count)
        size = int(RATE*duration*rng.uniform(0.45, 1.65)/1000)
        intensity = rng.uniform(0.25, 1.0)
        freq = rng.uniform(95, 235) if material == "mud" else rng.uniform(680, 1680)
        previous = 0.0
        for j in range(size):
            t = j/size
            point = (start+j) % count
            previous += fast*(rng.uniform(-1, 1)-previous)
            grain = previous
            if material == "mud":
                # A tread block lifts, releases suction and throws a wet clump.
                grain += 0.44*sin(tau*freq*j/RATE*(1.9-0.8*t))
            elif material in ("water", "ice"):
                grain += 0.25*sin(tau*freq*j/RATE*(1+0.6*t))
            elif material == "snow":
                grain *= 1.8 if rng.random() < 0.2 else 0.5
            samples[point] += intensity*grain*(1-t)**3*min(1, t*24)

    mean = sum(samples)/count
    rms = sqrt(sum((x-mean)**2 for x in samples)/count)
    pcm = [round(28500*tanh((x-mean)*0.20/rms)) for x in samples]
    out = BytesIO()
    with wave.open(out, "wb") as stream:
        stream.setparams((1, 2, RATE, count, "NONE", ""))
        stream.writeframes(struct.pack(f"<{count}h", *pcm))
    return out.getvalue()
