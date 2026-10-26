# Bundled audio credits

Sources checked and downloaded October 23, 2026. These sounds are incorporated
into Shabbos Clock's alarm functionality, not offered as a separate sound pack.

## Electronic Beat.wav

Original: **Electronic Ringtone Alarm**, by **Alexander / Orange Free Sounds**.

- Source: https://orangefreesounds.com/electronic-ringtone-alarm/
- License: **Creative Commons Attribution-NonCommercial 4.0 International**
  (CC BY-NC 4.0), https://creativecommons.org/licenses/by-nc/4.0/
- Legal code: https://creativecommons.org/licenses/by-nc/4.0/legalcode

Noncommercial use with attribution. Obtain commercial permission or replace
this asset before commercial use/distribution. This license applies to the
audio, not the rest of the app. No creator endorsement is implied.

## Rhythm.wav

Original: **Phone Ringtone Rhythm**, by **SoundReality / Jurij**, via Pixabay.

- Source: https://pixabay.com/sound-effects/musical-phone-ringtone-rhythm-455516/
- License: **Pixabay Content License**,
  https://pixabay.com/service/license-summary/
- Full terms: https://pixabay.com/service/terms/

## Cabinet.wav

Original: **Phone Ringtone Cabinet**, by **SoundReality / Jurij**, via Pixabay.

- Source: https://pixabay.com/sound-effects/film-special-effects-phone-ringtone-cabinet-356927/
- License: **Pixabay Content License**,
  https://pixabay.com/service/license-summary/
- Full terms: https://pixabay.com/service/terms/

Pixabay allows use and adaptation subject to its terms, including a restriction
on standalone redistribution. Credits are included even though attribution is
not required by that license.

## Changes and preparation

All three MP3 sources were decoded to 16-bit PCM WAV, retaining sample rate and
stereo channels. Near-silence was trimmed at the ends, 3 ms boundary fades were
added, and gain was adjusted with linked stereo limiting. The app's Sound library
includes creator credits, original source links, licenses, and this modification
notice.

Target: approximately -12 dBFS RMS, with a -1 dBFS sample peak ceiling. RMS
measures signal level, not perceived loudness or speaker output. The three
original tones retain their previously increased levels. All clips are shorter
than 30 seconds and can be repeated/trimmed by the notification renderer.

`Design/Audio/prepare_sounds.py` accepts a decoded 16-bit WAV and an output path.
Decode source MP3s first using macOS `afconvert -f WAVE -d LEI16`.
`Design/Audio/levels.json` records durations, measurements, and SHA-256 hashes of
decoded sources and final WAVs. Source MP3s are not bundled separately.
