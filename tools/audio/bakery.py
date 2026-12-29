"""Original Galpi sound effects. Run with Python 3, numpy and scipy.

The ambient texture uses circular filtering; every sample is part of the
loop, so the player should loop the entire WAV from frame zero.
"""
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

OUT = Path(__file__).resolve().parents[2] / "assets" / "audio"
RATE = 24000
RNG = np.random.default_rng(70927)
TAU = 2 * np.pi


def time(seconds):
    return np.arange(round(RATE * seconds)) / RATE


def canvas(seconds):
    return np.zeros((len(time(seconds)), 2))


def add(track, sound, start=0, gain=1, pan=0):
    """Constant-power panning, wrapping tails that cross the loop boundary."""
    i = round(start * RATE) % len(track)
    layer = (sound * gain)[:, None] * np.sqrt([1 - pan, 1 + pan])
    n = min(len(track) - i, len(sound))
    track[i:i+n] += layer[:n]
    track[:len(sound)-n] += layer[n:]


def grain(t, lo, hi):
    noise = RNG.standard_normal(t.size)
    f = np.fft.rfftfreq(t.size, 1 / RATE)
    # Smooth bandpass in the discrete spectrum preserves periodicity.
    shape = 1 / np.sqrt((1 + (lo / np.maximum(f, 1e-8))**6) * (1 + (f / hi)**8))
    shape[0] = 0
    raw = np.fft.irfft(np.fft.rfft(noise) * shape, n=t.size)
    return raw / raw.std()


def osc(freq):
    return np.sin(np.cumsum(freq) * TAU / RATE)


def fade(t, attack=.003, release=.01):
    return np.sin(np.minimum(1, t / attack) * np.pi / 2)**2 * np.sin(
        np.minimum(1, (t[-1] - t) / release) * np.pi / 2)**2


def hit(track, at, hz, level, pan=0, decay=.025):
    """A soft transient on a small hollow wooden object."""
    t = time(7 * decay)
    body = osc(hz * (1 + .45 * np.exp(-t / .008))) + .4 * osc(hz * (2.39 + .1 * np.exp(-t / .01)))
    snap = grain(t, 650, 3900) * np.exp(-t / .006)
    add(track, (.44 * snap + body * np.exp(-t / decay)) * fade(t, .001), at, level, pan)


def save(name, track, db):
    # Match the loudest 80 ms between SFX; account for the higher perceived
    # loudness of upper midrange sounds and avoid boosting sub-bass transients.
    def above(hz):
        return sosfilt(butter(2, hz, btype="high", fs=RATE, output="sos"), track, axis=0)
    weighted = above(65) + .55 * above(1650)
    sums = np.cumsum(np.mean(weighted**2, axis=1))
    n = round(RATE * .08)
    level = np.sqrt(np.max(sums[n:] - sums[:-n]) / n)
    track *= min(10**(db/20) / level, .78 / np.max(np.abs(track)))
    wavfile.write(OUT / (name + ".wav"), RATE, np.rint(track * 32767).astype("<i2"))


def outside():
    track = canvas(23)
    t = time(23)
    gusts = 1 + .24 * np.sin(TAU * t * 2 / 23) + .18 * np.sin(TAU * t * 5 / 23 + 2.3)
    add(track, grain(t, 68, 210), gain=.4)
    add(track, grain(t, 110, 560) * gusts, gain=.34, pan=.1)
    for pan in [-.86, .86]:
        swirl = 1 + .25 * np.sin(TAU * t * 3 / 23 + pan * 2)
        add(track, grain(t, 135, 760) * gusts * swirl, gain=.29, pan=pan)
        add(track, grain(t, 840, 3300) * gusts**2 * swirl, gain=.075, pan=pan)
    # A little oven along one wall. Coals shift softly under the open window.
    add(track, grain(t, 185, 425) * (1 + .12 * grain(t, .33, 2)), gain=.26, pan=-.38)
    for _ in range(96):
        at = RNG.uniform(0, 23)
        u = time(.12)
        sound = grain(u, 540, RNG.uniform(950, 4200)) * np.exp(-u / RNG.uniform(.004, .024))
        add(track, fade(u, .0015) * sound, at, RNG.uniform(.15, .92), RNG.uniform(-.7, -.16))
    # Far-away birds, with tiny irregularities within each breath and faint reflections.
    for at, high, pan, durations in [(1.68, 2530, .64, [.17, .10, .14]),
                                     (7.75, 1890, -.52, [.26, .18]),
                                     (13.88, 2660, .37, [.18, .11]),
                                     (18.23, 2180, -.78, [.23, .09, .141])]:
        for duration in durations:
            u = time(duration)
            f = high * np.interp(u / duration, [0, .24, .56, .82, 1], [.74, .92, 1.03, .97, .76])
            f += 44 * np.sin(TAU * u * 22) + RNG.uniform(-200, 260)
            chirp = (osc(f) + .08 * osc(2.01 * f) + .06 * grain(u, 2100, 3800))
            chirp *= np.sin(np.pi * u / u[-1])**1.3 * RNG.uniform(.39, .68)
            add(track, chirp, at, 1, pan)
            add(track, chirp, at + .097, .18, -pan / 2)
            at += duration + RNG.uniform(.022, .109)
    save("ambience", track, -25)


def desk():
    a = canvas(.55)
    for at, duration, strength, pan in [(0, .13, .4, -.31), (.056, .31, 1, 0), (.31, .21, .6, .26)]:
        t = time(duration)
        sweep = np.sin(np.pi * t/t[-1])**1.8
        flutter = (1 + .24 * grain(t, 28, 79)) * sweep
        sheet = grain(t, 240, 640) + grain(t, 900, 4400) * .48 + grain(t, 3200, 6200) * .14
        add(a, sheet * flutter, at, strength, pan)
    hit(a, .343, 190, 1.2)
    save("paper", a, -22)

    a = canvas(.20)
    hit(a, 0, 628, 1, decay=.016)
    hit(a, .029, 406, .43, decay=.021)
    save("tap", a, -22)

    a = canvas(.48)
    hit(a, .006, 144, 1, decay=.044)
    hit(a, .015, 353, .46)
    hit(a, .093, 676, .15, decay=.016)
    hit(a, .135, 282, .28)
    save("stamp", a, -17)


def voices():
    for name, bend, length, formants in [
        ("galpi", [435, 538, 525, 510, 552, 785, 857, 715], .326, [1020, 2310]),
        ("baker", [164, 190, 168, 161, 188, 240, 296, 233], .462, [430, 1240]),
    ]:
        t = time(length)
        pitch = np.interp(t, np.linspace(0, length, len(bend)), bend) + 5 * np.sin(TAU*t*13)
        glottis = sum(osc(pitch*i) / i**1.25 for i in range(1, 11)) + .04 * grain(t, 600, 2850)
        voice = .70 * glottis
        for f in formants:
            resonator = butter(1, [f*.865, f*1.16], btype="band", fs=RATE, output="sos")
            voice += sosfilt(resonator, glottis)
        voice *= fade(t, .029, .074) * (1 - .6*np.exp(-((t/length-.45)/.11)**2))
        a = canvas(length + .13)
        add(a, voice)
        add(a, voice, .054, .08, -.48)
        add(a, voice, .089, .06, .54)
        save(name, a, -21)
    a = canvas(.71)
    for at, f, duration, strength, pan in [(0, 420, .28, 1, 0), (.36, 352, .18, .57, .23),
                                           (.529, 314, .15, .32, .31)]:
        t = time(duration)
        bounce = osc(f*(.77 + .58*np.sin(3.9*t/duration) + .12*np.sin(23*t/duration)))
        add(a, bounce * fade(t, .006, .062) * np.exp(-3*t/duration), at, strength, pan)
        hit(a, at, 231, strength*.35, pan, decay=.019)
    save("bun", a, -19)


def props():
    a = canvas(1.17)
    hit(a, 0, 435, .89)
    t = time(.97)
    hiss = grain(t, 500, 1900) + .6 * grain(t, 2350, 6600)
    add(a, hiss * fade(t, .13, .52) * np.exp(-1.48*t), .04, .42)
    hit(a, .813, 263, 1, decay=.04)
    hit(a, .887, 430, .43)
    save("steam", a, -21)

    a = canvas(.83)
    for i in range(15):
        t = time(RNG.uniform(.08, .25))
        rustle = grain(t, 430, RNG.uniform(1300, 3100)) + .26*grain(t, 3200, 7400)
        add(a, rustle * fade(t, .034, .067), .04*i, RNG.uniform(.2, 1), .5*np.sin(i*.62))
    hit(a, .109, 585, .97)
    hit(a, .592, 368, .65)
    save("leaves", a, -23)


def sparkle():
    for name, duration, count in [("hint", .86, 8), ("finish", 1.586, 26)]:
        a = canvas(duration)
        for i in range(count):
            progress = i / count
            at = (duration - .53) * progress**1.5
            f = RNG.uniform(1040, 3250)
            if i == 0:
                f = 928 if name == "hint" else 766
            t = time(duration-at-.003)
            glint = sum(scale * np.sin(TAU*f*ratio*t) * np.exp(-t*ratio*6.9)
                        for ratio, scale in [(1, 1), (1.009, .48), (2.51, .22)])
            level = 1 if i == 0 else RNG.uniform(.075, .23) * (1 - progress*.5)
            add(a, glint * fade(t, .008, .18), at, level, RNG.uniform(-.75, .75) if i else 0)
        t = time(duration)
        add(a, grain(t, 1520, 6500) * fade(t, .12, .54) * np.exp(-t*3), gain=.064)
        save(name, a, -23 if name == "hint" else -21)


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True, parents=True)
    outside()
    desk()
    voices()
    props()
    sparkle()
