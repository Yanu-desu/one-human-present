"""Build One Human Present cues with just the Python standard library."""

import array
from math import exp, log10, sin, sqrt, tau
from pathlib import Path
from random import Random
import sys
import wave

RATE = 24000
OUT = Path(__file__).resolve().parent.parent


# Set the output level and interleave the channels for the WAV file.
def render(name, tracks, db):
    count = len(tracks[0])
    rms = sqrt(sum(sum(v*v for v in t) for t in tracks) / (count * len(tracks)))
    peak = max(max(map(abs, t)) for t in tracks)
    gain = min(10**(db/20) / rms, 0.87/peak)
    pcm = array.array('h')
    for frame in zip(*tracks):
        for v in frame:
            pcm.append(round(v * gain * 32767))
    if sys.byteorder == 'big':
        pcm.byteswap()
    with wave.open(str(OUT / f'{name}.wav'), 'wb') as f:
        f.setparams((len(tracks), 2, RATE, count, 'NONE', ''))
        f.writeframes(pcm.tobytes())
    print(f'{name}: {count/RATE:.2f}s, {len(tracks)}ch, peak {peak*gain:.2f}, {20*log10(rms*gain):.1f} dBFS')


def paper_noise(rng):
    # Decorrelate high-frequency fibres from the lower scrape of a stiff card.
    previous = 0.0
    mid = 0.0
    while True:
        white = rng.uniform(-1, 1)
        mid += 0.34 * (white - mid)
        yield mid + 0.19 * (white - previous)
        previous = white


def add(track, time, source):
    start = round(time*RATE)
    for i, v in enumerate(source):
        track[(start+i) % len(track)] += v


# Layer decaying tones to give each impact a short metallic ring.
def tap(track, time, base, level, duration=0.13):
    for ratio, scale, decay in [(1, 0.54, 6), (2.42, 0.34, 12), (5.15, 0.25, 16)]:
        add(track, time, (level * scale * sin(tau*base*ratio*i/RATE) * exp(-decay*i/(RATE*duration))
                          for i in range(round(duration*RATE))))


# Mix delayed copies into the sound to simulate room reflections.
def room(track, delays):
    dry = track[:]
    for delay, gain in delays:
        start = round(delay*RATE)
        for i in range(start, len(track)):
            track[i] += dry[i-start] * gain


# Generate the paper sounds used when selecting a card.
def card():
    t = [0.0] * round(0.35*RATE)
    sand = paper_noise(Random(49))
    for i in range(round(0.19*RATE)):
        x = i/(0.19*RATE)
        t[i] = sin(x*3.14159)**1.5 * (next(sand)*0.67 + 0.04*sin(400*x + 490*x*x))
    tap(t, 0.108, 480, 0.37)
    tap(t, 0.171, 184, 0.84)
    tap(t, 0.192, 527, 0.42)
    render('card', [t], -18)


def printer():
    t = [0.0] * round(1.25*RATE)
    rng = Random(381)
    grit = paper_noise(rng)
    tap(t, 0.02, 348, 0.9)
    for j in range(3):
        start = 0.088 + j*0.309
        n = round(0.262*RATE)
        for i in range(n):
            x = i/n
            motor = 260*x + 90*x*x if j != 1 else 440*x - 90*x*x
            t[round(start*RATE)+i] += min(1, 15*x, 12*(1-x)) * (0.14*sin(motor) + 0.065*sin(motor*3.02) + 0.31*next(grit))
        for k in range(32):
            if rng.random() < 0.77:
                tap(t, start+0.0076*k, 1350+rng.randrange(90), 0.42, 0.017)
        tap(t, start+0.26, 440, 0.52)
    tap(t, 1.015, 157, 0.88)
    tap(t, 1.04, 311, 0.42)
    render('print', [t], -17)


# Build the two buzzers heard in the gate recording.
def gate():
    t = [0.0] * round(2.4*RATE)
    rng = Random(2026)
    for start, pitch, level, length in [(0.14, 166, 1.0, 0.45), (1.18, 158, 0.69, 0.51)]:
        tap(t, start, 532, 1.1*level)
        tap(t, start+0.014, 1759, 0.7*level)
        for i in range(round(length*RATE)):
            sec = i/RATE
            phase = tau*pitch*sec + 0.23*sin(tau*13*sec)
            motor = sin(phase) + 0.58*sin(phase*3) + 0.32*sin(phase*5) + 0.24*sin(phase*7)
            env = min(1, sec*50, (length-sec)*32) * (0.84 + 0.16*sin(phase/3))
            t[round((start+0.075)*RATE)+i] += level*env*(0.38*motor + 0.045*rng.uniform(-1, 1))
    room(t, [(0.039, 0.27), (0.087, -0.21), (0.13, 0.16), (0.217, 0.11), (0.353, 0.049)])
    render('gate', [t], -16)


# Create the monitor recording for Mim's case.
def monitors():
    t = [0.0] * (RATE * 3)
    # Separate pitches make the skipped beat audible without stereo playback.
    for beat, pitch, skip in [(0.84, 548, -1), (0.46, 824, 3)]:
        for i in range(6):
            stamp = 0.12 + beat*i + (0.16 if skip == 3 else 0.0)
            if stamp > 2.74 or i == skip:
                continue
            tap(t, stamp, 82, 0.3, 0.21)
            add(t, stamp, (0.45 * sin(100*x)**2 * sin(pitch*2*x)
                           for x in (tau*j/(2*RATE) for j in range(RATE//100))))
            add(t, stamp+0.04, (0.26*sin(j*tau*pitch/RATE)*min(1, j/94, (2210-j)/420)
                                for j in range(2210)))
    room(t, [(0.047, 0.19), (0.091, -0.07)])
    render('mim', [t], -18)


# Build the recorded mechanical impact for Sable's case.
def stamp():
    t = [0.0] * (RATE * 3)
    for f, amp in [(428, 0.29), (661, 0.21), (1087, 0.14), (1761, 0.064)]:
        add(t, 0.09, (amp*sin(tau*f*j/RATE)*exp(-4.1*j/RATE) for j in range(RATE*2)))
    for k, when in enumerate([1.11, 2.01]):
        for j in range(round(0.23*RATE)):
            x = j/RATE
            t[round(when*RATE)+j] += 0.11*sin(13.65*x)**2 * sin(tau*((836-35*k)*x-821*x*x)+1.9*sin(152*x))
        tap(t, when+0.235, 120, 1.3, 0.23)
        tap(t, when+0.238, 379, 0.83, 0.13)
        tap(t, when+0.265, 993, 0.48)
        tap(t, when+0.39, 391, 0.39)
    room(t, [(0.028, 0.33), (0.068, -0.17), (0.145, 0.1)])
    render('sable', [t], -18)


# Recreate the fan cue for Vesper's case.
def ventilation():
    frames = RATE*3
    t = [0.0] * frames
    grain = paper_noise(Random(637))
    rotor = 0.0
    for i in range(frames):
        x = i/RATE
        speed = 1 - (217/637) * (1 - exp(-2.7*max(0, x-0.81)))
        rotor += tau*178*speed/RATE
        wind = (0.78+0.22*sin(rotor/9)) * (0.4*next(grain) + 0.23*sin(rotor) + 0.1*sin(rotor*2))
        t[i] = wind * speed * min(1, x*11, (3-x)*4)
    tap(t, 0.79, 510, 0.94)
    tap(t, 0.822, 291, 1.18)
    render('vesper', [t], -18)


# Build the continuous background loop for the shelter.
def bunker():
    # All oscillators complete whole cycles. Warm up air filters on their own
    # trailing noise so there is no transient at the loop point.
    seconds = 36
    n = seconds*RATE
    tracks = []
    for channel in range(2):
        rng = Random(127+channel)
        air = array.array('f', (rng.uniform(-1, 1) for _ in range(n)))
        slow, fast = 0.0, 0.0
        track = array.array('f', [0])*n
        for i in range(-RATE, n):
            slow += 0.006 * (air[i] - slow)
            fast += 0.061 * (air[i] - fast)
            if i < 0:
                continue
            x = tau*i/n
            fan = 0.31*sin(1980*x) + 0.22*sin(3960*x + 0.44*sin(7*x)) + 0.069*sin(7920*x)
            room_tone = 0.17*sin(2637*x + channel*0.14) + 0.08*sin(5599*x + 0.6*sin(3*x))
            distant = 0.105*sin(10417*x + channel*0.59 + 0.7*sin(8*x)) * (0.5-0.5*sin(2*x))**3
            track[i] = (fan*(0.73+0.19*sin(4*x)) + room_tone*(0.48+0.41*sin(x))
                        + distant + (slow*1.4+fast*0.41)*(0.95+0.23*sin(3*x+channel)))
        # Distant pipe strain and occasional cooling metal. Time offsets and
        # different gains put the taps to either side of the chair.
        for j, start in enumerate([4.15, 5.02, 13.71, 22.92, 23.51, 23.88, 31.19]):
            side = j%2 == channel
            tap(track, start + (0.004 if side else 0), 141+j*26, 0.23 if side else 0.47, 1.7)
            tap(track, start+0.098, 622+j*13, 0.048, 1.05)
        tracks.append(track)
    render('bunker', tracks, -22)


if __name__ == '__main__':
    card()
    printer()
    gate()
    monitors()
    stamp()
    ventilation()
    bunker()
