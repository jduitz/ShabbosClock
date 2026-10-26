"""Prepare decoded 16-bit WAVs: python3 prepare_sounds.py input.wav output.wav.

Retains sample rate/stereo image. Trims only near-silence at the ends, adds
3 ms boundary fades, and targets -12 dBFS RMS with a linked stereo limiter
at -1 dBFS (2 ms anticipation, 80 ms release). No external dependencies.
"""
import array
import hashlib
import json
import math
from pathlib import Path
import sys
import wave


def prepare(source, destination):
    with wave.open(str(source), "rb") as audio:
        assert audio.getsampwidth() == 2 and audio.getcomptype() == "NONE"
        rate, channels = audio.getframerate(), audio.getnchannels()
        samples = array.array("h", audio.readframes(audio.getnframes()))
    if sys.byteorder != "little":
        samples.byteswap()
    original_frames = len(samples) // channels
    peaks = [max(abs(samples[i * channels + c]) for c in range(channels))
             for i in range(original_frames)]
    active = [i for i, value in enumerate(peaks) if value > 32768 * 10 ** (-60 / 20)]
    assert active, "Source is silent"
    padding = round(rate * 0.01)
    start = max(0, active[0] - padding)
    end = min(original_frames, active[-1] + padding + 1)
    values = [s / 32768 for s in samples[start * channels:end * channels]]
    frames = len(values) // channels
    assert 0 < frames / rate < 30
    fade = round(rate * 0.003)
    for frame in range(fade):
        for channel in range(channels):
            values[frame * channels + channel] *= frame / fade
            values[(frames - frame - 1) * channels + channel] *= frame / fade
    peaks = [max(abs(values[i * channels + c]) for c in range(channels))
             for i in range(frames)]
    ceiling = 10 ** (-1 / 20)
    release = math.exp(-1 / (rate * 0.08))
    attack = math.exp(-1 / (rate * 0.002))
    target = 10 ** (-12 / 20)
    source_rms = math.sqrt(sum(s * s for s in values) / len(values))
    gain = target / source_rms
    for _ in range(40):
        envelope = array.array("f")
        previous = 1.0
        for peak in peaks:
            needed = min(1.0, ceiling / max(peak * gain, 1e-12))
            previous = min(needed, 1 - (1 - previous) * release)
            envelope.append(previous)
        following = 1.0
        for frame in range(frames - 1, -1, -1):
            following = min(envelope[frame], 1 - (1 - following) * attack)
            envelope[frame] = following
        output = [value * gain * envelope[i // channels] for i, value in enumerate(values)]
        rms = math.sqrt(sum(s * s for s in output) / len(output))
        if abs(20 * math.log10(rms / target)) < 0.01:
            break
        gain *= target / rms
    assert abs(20 * math.log10(rms / target)) < 0.02
    assert max(abs(s) for s in output) <= ceiling + 1e-6
    encoded = array.array("h", [round(s * 32768) for s in output])
    assert max(abs(s) for s in encoded) < 32767
    if sys.byteorder != "little":
        encoded.byteswap()
    with wave.open(str(destination), "wb") as audio:
        audio.setnchannels(channels)
        audio.setsampwidth(2)
        audio.setframerate(rate)
        audio.writeframes(encoded.tobytes())
    return {
        "file": destination.name,
        "decoded_source_sha256": hashlib.sha256(source.read_bytes()).hexdigest(),
        "output_sha256": hashlib.sha256(destination.read_bytes()).hexdigest(),
        "seconds": frames / rate,
        "sample_rate": rate,
        "channels": channels,
        "trim_start_seconds": start / rate,
        "trim_end_seconds": (original_frames - end) / rate,
        "source_rms_dbfs_after_trim": 20 * math.log10(source_rms),
        "output_rms_dbfs": 20 * math.log10(rms),
        "output_peak_dbfs": 20 * math.log10(max(abs(s) for s in output)),
    }


if __name__ == "__main__":
    print(json.dumps(prepare(Path(sys.argv[1]), Path(sys.argv[2])), indent=2))
