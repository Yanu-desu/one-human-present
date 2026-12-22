"""Regenerate the four interview scores and short player feedback sounds.

Run from this directory with python -B score.py. All sounds use oscillators,
resonators and filtered noise. No sample library or external input is used.
"""

from array import array
from functools import lru_cache
from math import exp, sin, tau
from random import Random

from synthesize import RATE, add, paper_noise, render, room, tap

BPM = 60
BEAT = 60 / BPM
BAR = 4 * BEAT
BARS = 8
FRAMES = round(RATE * BAR * BARS)
WITNESSES = ('iona', 'mim', 'sable', 'vesper')

# The shelter hums A at 55 Hz. D minor hangs above it with an unresolved
# semitone whenever the second buzzer motif returns.
HARMONY = (
    (38, 45, 53), (38, 45, 52), (34, 41, 50), (34, 45, 52),
    (31, 43, 50), (36, 43, 51), (33, 45, 50), (33, 43, 49),
)
BELLS = (
    (0.75, 69), (1.5, 74), (3.5, 75), (5, 74), (8, 65), (10.5, 69),
    (13.25, 64), (16.75, 67), (17.5, 74), (19, 75), (21, 72),
    (24.5, 69), (26.25, 64), (28.75, 61), (31.5, 64),
)


def hz(midi):
    return 440 * 2**((midi-69)/12)


# Reuse the synthesized note when a pitch and instrument recur.
@lru_cache(maxsize=96)
def instrument(kind, pitch):
    """A bowed swell, a felt hammer, a brass key, or an exhaled whistle."""
    duration = {'bow': 7.8, 'felt': 3.6, 'brass': 1.9, 'breath': 5.0}[kind]
    n = round(duration*RATE)
    note = array('f')
    freq = hz(pitch)
    for i in range(n):
        sec = i/RATE
        phase = tau*freq*sec
        if kind == 'bow':
            # Broad, slow entrances overlap the neighbouring chord.
            envelope = sin(tau*i/(2*n))**2
            vibrato = sin(sec*5.02)*0.15
            tone = (0.75*sin(phase+vibrato) + 0.28*sin(1.003*phase)
                    + 0.18*sin(2*phase) + 0.044*sin(3*phase+vibrato))
        elif kind == 'breath':
            envelope = sin(tau*i/(2*n))**1.45
            tone = sin(phase + 0.33*sin(sec*4.17)) + 0.25*sin(phase*2.004)
        elif kind == 'felt':
            envelope = min(1, sec*58) * exp(-1.47*sec)
            tone = (sin(phase) + 0.36*sin(phase*1.0026)
                    + exp(-2.9*sec)*(0.33*sin(2*phase)+0.15*sin(3.013*phase)))
        else:
            envelope = min(1, sec*140)*exp(-2.95*sec)
            tone = sin(phase) + 0.38*sin(2.05*phase) + 0.17*sin(3.81*phase)
        note.append(tone * envelope * min(1, (n-i)/(RATE*0.09)))
    return note


# Build the witness variations on a common timeline for synchronized playback.
def score(who):
    track = array('f', [0])*FRAMES

    def play(beat, kind, pitch, gain):
        add(track, beat*BEAT, (v*gain for v in instrument(kind, pitch)))

    for bar, (root, fifth, color) in enumerate(HARMONY):
        # Negative pickups and long releases intentionally wrap through zero.
        play(4*bar-1.95, 'bow', root, 0.48)
        play(4*bar-1.38, 'bow', color, 0.21)
        if who == 'iona':
            play(4*bar-1.71, 'bow', fifth, 0.18)
            play(4*bar+2.75, 'felt', fifth+12, 0.13)
        elif who == 'mim':
            play(4*bar-0.69, 'breath', fifth+12, 0.13)
        elif who == 'sable':
            for shift, key, vel in [(0, root+12, 0.32), (1.5, fifth+12, 0.17), (2, color, 0.21)]:
                play(4*bar+shift, 'felt', key, vel)
            play(4*bar+3.5, 'brass', fifth+12, 0.09)
        else:
            play(4*bar-0.82, 'breath', color+12, 0.19)
            play(4*bar-0.67, 'breath', color+12.06, 0.11)

    for i, (beat, pitch) in enumerate(BELLS):
        if who == 'iona':
            play(beat, 'felt', pitch, 0.29)
            if i in (0, 5, 7, 11):
                play(beat+0.46, 'brass', pitch, 0.067)
        elif who == 'mim':
            # Her imitation occasionally anticipates the original.
            play(beat, 'felt', pitch, 0.25)
            play(beat+(-0.38 if i%3 else 0.62), 'brass', pitch-11.94, 0.16)
        elif who == 'sable':
            play(beat, 'brass', pitch, 0.15)
        elif i % 2 == 0:
            # Remove each alternate entry, leaving an outline of the tune.
            play(beat, 'felt', pitch-12, 0.25)
            play(beat-2.1, 'breath', pitch, 0.09)

    # Circular reflections keep the tails of late notes in the next bar.
    dry = track[:]
    for delay, gain in [(0.117, 0.14), (0.241, -0.09), (0.632, 0.078), (1.46, 0.047)]:
        add(track, delay, (v*gain for v in dry))
    render('score_'+who, [track], -21)


def deal():
    # Three sleeves catching on the steel edge.
    track = [0.0]*round(RATE*0.48)
    rustle = paper_noise(Random(44))
    for j in range(3):
        offset = 0.104*j
        n = round(RATE*0.103)
        add(track, offset, (0.44*next(rustle)*sin(tau*i/(2*n))**2 for i in range(n)))
        tap(track, offset+0.073, 291+47*j, 0.64, 0.105)
    room(track, [(0.019, 0.17), (0.072, 0.09)])
    render('deal', [track], -19)


def resolution(won):
    name = 'success' if won else 'failure'
    track = [0.0]*round(RATE*(1.55 if won else 1.65))
    # One resolves upward to D, the other folds into the sound of a stalled reel.
    pitches = (50, 57, 62) if won else (51, 50, 45)
    for j, pitch in enumerate(pitches):
        start = j*0.133
        n = round(RATE*1.05)
        for i in range(n):
            t = i/RATE
            phase = tau*hz(pitch)*(t if won else t-0.16*t*t)
            tone = sin(phase) + 0.27*sin(2.004*phase) + 0.12*sin(3.02*phase)
            track[round(start*RATE)+i] += min(1, t*37) * exp(-4*t) * (1-i/n) * tone
        if won:
            tap(track, start, hz(pitch+12), 0.25, 0.28)
    if not won:
        tap(track, 0.029, 101, 1.17, 0.42)
        tap(track, 1.03, 160, 0.34, 0.16)
    room(track, [(0.066, 0.23), (0.143, 0.18)])
    render(name, [track], -19)


# Layer two impacts into one footstep.
def step():
    track = [0.0]*round(RATE*0.32)
    grit = paper_noise(Random(61))
    for offset, freq, level in [(0.01, 98, 0.76), (0.094, 154, 0.38)]:
        tap(track, offset, freq, level, 0.19)
        n = round(0.11*RATE)
        add(track, offset-0.009, (level*0.22*next(grit)*sin(tau*i/(2*n))**2 for i in range(n)))
    room(track, [(0.03, 0.19)])
    render('step', [track], -22)


# Export the music loops and short gameplay cues in one batch.
if __name__ == '__main__':
    deal()
    resolution(True)
    resolution(False)
    step()
    for witness in WITNESSES:
        score(witness)
