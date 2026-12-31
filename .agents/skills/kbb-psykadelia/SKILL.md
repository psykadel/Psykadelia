---
name: kbb-psykadelia
description: Continuously improve Psykadelia’s scenes, spectroscopes and full-screen Specials during sessions limited by time or remaining Codex quota. Follow the user’s priorities and use current catalog sizes and playback quality to decide where to focus any unallocated effort.
---

# Improve Psykadelia

## Establish the stopping point first

Use the user's duration, minimum remaining Codex percentage, or both. If neither is given, ask “How long should I work, or what percentage of Codex quota should I leave?” and wait before starting. Clarify unusable values. Disregard budgets from previous runs.

Record the start using a reliable clock and calculate a deadline if a duration was given. If both limits apply, the first one reached ends the session. Include assessment, research, rendering, tests and final verification in the budget. Preserve the original start, limits and last measurements through context changes.

When a quota floor applies, read `mcp__codex_app__get_usage_limits({})` before starting, between cycles, before expensive work and at wrap-up. Prefer `rateLimitsByLimitId.codex`, falling back to the legacy Codex `rateLimits` view. For each available window compute `clamp(100 - usedPercent, 0, 100)`. Use the requested window or otherwise the lowest valid remaining percentage. Never infer quota from tokens, time or credits. A missing reading or named window is unavailable. Retry a missing reading once. If still unavailable, stop, report why and ask whether to use a different measurable window or a time-only limit. Never silently drop a quota floor.

Check elapsed time throughout. Shorten cycles and check more frequently near either limit. Reserve enough for a final build, visual review, tests and the First Light player based on measured costs. Budget for one chapter per retained visual change. Render in batches as the catalog grows. Keep a verified result ready as you go. Spend spare capacity on the next useful comparison, improvement or validation. Never end after the first win, run out the clock with busywork, or start work that cannot safely finish. Stop at the deadline or at/below the quota floor, including at entry. If genuinely blocked, explain why.

## Choose the focus for this session

Read `AGENTS.md` and inspect the working changes first. Protect existing edits. Work locally on main. This skill alone authorizes no commit, push, release or installation. Preserve driver-free Mac system audio, privacy, fullscreen and windowed controls, Reduce Motion and the simple interface.

Honor the user’s focus, exclusions and time split first. If they specify only part of the budget, apply the following guidance to the remainder within their scope. When they leave the focus open, choose it without asking them to set a ratio.

1. Count the current catalog from the engine at the start of the session. Use `WORLDS` in `engine/src/choreography.rs`, `Design::ALTERNATES.len()` in `engine/src/spectroscope.rs` and `Special::ALL.len()` in `engine/src/special.rs`. Exclude the base mesh, variations and palette swaps.
2. Review the actual app and renderer. Favor categories with few distinct choices, especially where repetition is visible. Weigh that gap against how often each category appears, weak musical responses, visual defects and measured performance problems. A single improvement to a frequently seen design may help more than another entry in a small catalog.
3. Reserve time for verification, then briefly share the counts, the proposed split of improvement effort and the main reason for it. A short run can focus on one worthwhile experiment. Keep playback probabilities separate from development priorities.

For example, with 234 scenes, 30 alternate spectroscopes and one Special, every Special appearance shows the same piece. That could justify spending 40% of improvement effort on Specials, 25% each on scenes and spectroscopes, and 10% on performance. Choose a fresh split each session. If Specials become plentiful while spectroscopes still repeat, shift more effort to spectroscopes.

## Assess the visuals

- **Scenes.** Follow the focal subject, camera, scale, depth and light through a musical phrase. Look for worlds that share the same silhouette or motion, lose interest in quiet passages or become cluttered at peaks.
- **Spectroscope designs.** Compare outlines, materials, geometry and movement. Follow bass, pitch changes, attacks and stereo separation through the form. Try distinct ways to show the same sound, such as a surface that folds at each onset or filaments that separate as a chord widens. A palette swap alone adds little variety.
- **Together.** Check whether the spectrum stays legible and the scene retains its focal point. Watch for bloom, occlusion and edge clipping in wide and tall windows. Inspect scene transitions and spectroscope entrances, fades and handoffs separately and when they coincide, including with Reduce Motion.

## Apply four equal quality priorities to every category

Judge each area against all four priorities after each round. Compare the same musical passages, resolution, seed where available and machine conditions. Prioritize the weakest results and ideas that improve several dimensions together.

- **Graphical excellence.** Inspect silhouette, focus, depth, lighting, fine detail and motion at full size. Explore advanced shading, sampling and compositing. Check dark passages, bright peaks, shimmer, aliasing and frame pacing.
- **Psychedelic intensity.** Use perception research and psychedelic art to experiment with optical illusions, color relationships, geometry, apparent motion and shifting depth. Also draw inspiration from ancient cultures and mythologies. Study a tradition’s art, architecture or stories in context and let the music transform its motifs. Try a labyrinth whose walls unravel into a single thread as a chord resolves, or a figure that becomes its own background as harmonies change. Seek immersion while avoiding harsh flashes, disorientation and fatigue.
- **Visual variety.** Change how forms move, transform, interact and hand off to each other. Look for repeated silhouettes, rhythms or predictable sequences over long plays. Let familiar motifs return transformed, with room for emergent surprises and quiet passages.
- **Musical synchronization.** Trace audible events through analysis to pixels. Test precise attacks, melody, instrument separation, phrasing, dynamics, energy, mood and section changes. Compare passages at equal loudness and check whether a different instrument or rhythm produces a distinctly different gesture. Keep the response causal and low latency.

## Develop Specials

A **Special** takes the whole screen for a self-contained musical idea. Try a medium or rule the other two categories cannot express. In Ligature, a fish made of ASCII carries recent notes along its fins. Another piece might assemble and dissolve a voxel sculpture from individual chords. Give each its own identity, movement and ending. A recolor or a new skin on an existing instrument adds no new Special.

- Start from the live spectrum. Make different frequencies act on distinct parts of the image. Give attacks an immediate gesture and let sustained notes develop through space or time. Compare equal-loudness inputs, left and right placement, quiet passages and dense music.
- Count each original once in `Special::ALL`. Keep the independent scene and spectroscope rotations intact. The target share of **appearances** is `20% × min(1, Specials / (scenes + alternate spectroscopes))`. Count the starting scene and fully arrived designs. The underlying mesh, fade frames and variations do not add turns. Check small catalogs, parity and the cap.
- For close study use `SPECIAL=Ligature SCORE=2 START_FRAME=900 END_FRAME=2100 WIDTH=1280 HEIGHT=800 ./script/replay.sh ligature movie` or substitute the new name. Run `--expression` and `--motion` for every Special. Add a check that isolates how the piece uses the spectrum. Measure its cost with `SPECIAL=Ligature ./script/test.sh --cost`.
- Inspect an unforced entrance, full hold and return with a reproducible shuffle seed. Keep the README preview current as the catalogs grow. Check silence, Reduce Motion and frame cost through both fades. Keep study controls out of live playback.

## Repeat until the limit

1. Identify a specific moment that falls short. Research relevant advances using primary sources in computer graphics, generative art, perception, signal processing or music visualization. Turn a finding into a testable prediction about what the listener will see.
2. Prototype alternatives, implement the strongest candidate in the real pipeline and compare it against the previous best. Trace audio from `engine/src/analysis.rs` through `choreography.rs` and `renderer.rs`. For scenes inspect `casting.rs`, `worlds/` and scene shaders. For spectroscopes inspect `spectroscope.rs` for selection and phrasing, then `instruments.rs` and `instruments.wgsl` for the rendered form. Keep score annotations and forced pairings out of production.
3. Inspect moving sequences alongside their actual audio. Use silent analysis, synchronized audio/video review tools and timestamped frame sequences without playing through the speakers. Check before, during and after musical cues, plus complete transitions and extended unforced playback. Stills and numerical scores alone cannot establish the experience. Test contrasting genres, tempos, meters, dynamics and instrumentation, including sparse, dense, changing-tempo and unmetered material. Extend synthetic fixtures when coverage is missing. Keep a passage out of tuning for a fresh comparison.
4. Test for regressions. Retain only meaningful gains that preserve the other dimensions, usability, functionality, responsiveness, stability and real-time performance. Rework or undo only your own losing experiments. Update counts after additions or removals. Reassess the next experiment using the results, remaining budget and user priorities. Explain any significant shift in focus.

## Local checks and preview

Run from the project root. Use silent synthetic inputs and headless checks. Treat old verification reports as context. If sandboxed rendering reports `No Metal device`, retry with appropriate local Metal access.

For controlled comparisons, replay the same frame range with one variable changed at a time. For example, prefix the movie command below with `GALLERY=1200 SCENE_ROUTE=207 SPECTROSCOPE=Tide`. Repeat with `Oscillon`, then compare both designs on scene `162`. Use distinct output names. Choose relevant scenes and designs for the work at hand. Use `SCOPE_ONLY=1` to diagnose the spectroscope in isolation. Clear these overrides and verify natural pairings and timing in continuous playback.

- Run `./script/test.sh` and select relevant suites separately with `--music`, `--graphics`, `--expression`, `--motion`, `--transitions` and `--layout`. For spectroscope changes, use `--graphics` for response, pitch and geometry and `--motion` for movement. Build the final app with `./script/build_and_run.sh --build`. Check affected native flows as needed.
- Compare before/after frame times including slow frames, missed frames, input drops and onset-to-frame latency. Use `--cost` or `--pairs` for expensive scenes and transitions and `./script/soak.sh 60` for a timed Metal run, adjusting seconds to fit. Measure separately from movie readback. Repeat close results in alternating order to distinguish a persistent slowdown from run-to-run noise. Distinguish offline timing from live device latency.
- After visual changes follow `AGENTS.md` to regenerate and inspect the README montage, gallery and musical comparisons. Keep gallery coverage and labels current when scenes or spectroscope designs change. Check the pairings in `gallery_instrument` in `engine/src/studio.rs`. Respect local audio privacy and licensing rules.

Export fresh movies from the final retained code for the First Light player. Choose passages that show the changes across the selected categories. Show scene and spectroscope changes together when both changed. Include every new or revised Special. Label forced lineups and comparisons separately from ordinary playback. `SCORE=1` is Afterimage, `2` Heliotrope and `3` Glasshouse. The default movie lacks audio. This example renders 20 seconds at 60 fps. Adjust the range or omit frame bounds for a full piece.

```sh
set -e
name="psykadelia-$(date -u +%Y%m%dT%H%M%SZ)"
preview="$PWD/Verification/Loom/$name.mp4"
SCORE=2 START_FRAME=0 END_FRAME=1200 WIDTH=1280 HEIGHT=800 ./script/replay.sh "$name" movie
python3 script/check_preview.py "$preview"
echo "$preview"
```

Check the file exists, decodes with audible stereo content, has aligned tracks and regular frame timing, and visually inspect it across the passage. For full Afterimage add `--afterimage` to the checker. Re-export any affected clips after further changes. Keep the verified local files available.

### Windows Immersion review

When VR rendering changes, review binocular footage in First Light. From the repository root, use `source script/env.sh` then `STEREO_DIR="$PWD/Verification/Loom/stereo" cargo_local test --release --locked --offline --lib immersion::review::stereo -- --ignored --nocapture` with a fresh directory. The two silent 60 fps movies use the synthetic fixture and sample four scene and instrument pairings and two Specials with simulated head movement. The six-second excerpts shorten the holds and preserve the full transitions. Run the ignored test `immersion::review::all_artwork` without `STEREO_DIR` to check the entire catalogue. Copy [the stereo manifest](references/stereo.json) alongside them. Set `"stereo": true` only for two 8∶7 views side by side. Inspect each eye and the pair at the same timestamp. Label simulated head turns and forced cues. Record physical headset results separately.

## Build the First Light player

Use the bundled First Light player for the end-of-run review, even for a single reel. Keep it private. It works without an internet connection and has a searchable grid, two thumbnail poses, chapter links, listening cues, optional A/B comparisons, playback controls and MP4 downloads. Use the same format for scenes, spectroscopes, Specials and performance work.

- Group one to four related chapters per reel. Give each piece time to develop, typically 24–25 seconds for a Special. For example, use `SPECIAL=Anura,Meridian,Longwu SPECIAL_SPAN=1440 SCORE=1 START_FRAME=0 END_FRAME=4320 WIDTH=960 HEIGHT=600 ./script/replay.sh study movie`. Check each export with `python3 script/check_preview.py`. Use current names and timings. Exclude discarded work from movies, posters, search and downloads.
- Write a private manifest beside the movies using the [player guide](references/first-light.md). Give each chapter a short subject and a specific musical cue. Add a jump to a clear accent and matched musical comparisons when available. Include an unforced playback sample for rotation or transition changes. Offer the offline ZIP when storage permits.
- Run `python3 .agents/skills/kbb-psykadelia/scripts/first_light.py Verification/Loom/review.json Verification/Loom/player` from the project root. Choose a fresh output folder for each review. Serve only that folder through a personal HTTP Preview in Cloud or localhost on a local machine. Keep renders, inputs and archives out of Git.
- Check the served player, deep links, chapter boundaries, search, seeking, sound controls and downloads with audio muted. Confirm the current change list matches the player and that any ZIP opens offline. Verify the preview URL and byte-range requests for movie playback.

## Report

Lead with a clickable `Preview` link to the verified First Light player for this run. Link directly to a standout chapter when useful. Include separate links for normal playback and the offline gallery when built. If hosting is unavailable, link the local player or its verified ZIP. If the player cannot be built, link the verified current movie, render or tested app and explain the limitation. If nothing could be verified, say so. Never reuse an earlier review as the current result.

Report results by category, including Specials and performance where relevant. Use one short, plain-English bullet per significant improvement. Mention any planned area that was unchanged or went untested. Report actual elapsed time, last measured remaining percentage and window when applicable, and any validation limitations or blockers. Omit implementation detail and activity logs.
