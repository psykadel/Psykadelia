# First Light player

Build from the project root with Python 3, FFmpeg and ffprobe. Keep the manifest and media together in a private folder under `Verification/Loom`. All input paths are relative to the manifest. The destination must be new.

```sh
python3 .agents/skills/kbb-psykadelia/scripts/first_light.py Verification/Loom/review.json Verification/Loom/player
```

For the example study in the skill, use this `review.json`. Replace the lineup, timing and listening notes with those verified during the current run.

```json
{
  "context": "A curated lineup holds each Special for 24 seconds.",
  "archive": true,
  "reels": [
    {
      "title": "Light and sound",
      "song": "Afterimage",
      "file": "study.mp4",
      "tracks": ["Anura", "Meridian", "Longwu"]
    }
  ]
}
```

- Use the actual stereo score name and a verified 60 fps movie. Give each reel a descriptive title. The player uses the full movie duration and reads the chapter starts from the MP4 when the counts agree. Check their order. A single chapter starts at zero.
- A Special name loads its subject and listening cue from `docs/specials.md`. For other pieces or custom cues use an object such as `{"name":"Tide","subject":"A bowed spectrum above the water","cue":"Follow the bass along the lower edge","start":0,"accent":7}`. Times are seconds from the start of this reel. Use an integer for the optional accent jump just before a verified musical event. To handpick a poster, set `cover` to the time in seconds **within the chapter**. A second pose is chosen from the other half. Use a unique `id` for repeated names. Test links such as `#Anura`.
- Set `shuffle` to the relative path of a verified normal-playback movie and `spread` to the current two-pose JPEG from `script/specials.py` if available. Leave out missing options. The ZIP contains the same player and media. Extract the entire folder before opening `First Light.html`.
- For matched responses add `"comparisons": "pairs"` at the top level and a track such as `{"name":"Anura","takes":[{"age":8,"test":"kick","key":"Anura-early"}]}`. Use 800 × 500 WebP frames of the same pose and loudness from the expression suite, here `pairs/Anura-early-a.webp` and `pairs/Anura-early-b.webp`. Use the verified time within the piece for `age`. Prefer both early and late poses.
- Supported tests are `direction`, `vowel`, `vibrato`, `bass-slide`, `cymbal-pitch`, `kick`, `pan` and `polarity`. Match A and B to the labels in `assets/first-light/show.js`. Only enable `"samples": true` when every included test has matching half-second stereo fixtures such as `pairs/listen-kick-a.wav` and `pairs/listen-kick-b.wav`. Audition stays off until the listener opts in.
