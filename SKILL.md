---
name: video-tutorial-editing
description: Edit screen-recorded coding tutorials with FFmpeg, Auto-Editor, and Whisper while preserving instruction, screen demonstrations, natural pacing, and audio/video sync. Use for tutorial cleanup and alternate pacing edits, not cinematic or creative video work.
---

# Video Tutorial Editing

Produce a watchable tutorial, not merely the shortest timeline. The primary edit is to replace repetitive retakes with their strongest version and remove as much genuine idle silence as the evidence supports. Preserve the original file and make every output/report traceable to source timestamps.

The default deliverable is a complete fast-paced edit. Produce a conservative first pass only when the user explicitly requests one; do not hand off an incomplete pass as the final edit.

Read [the concrete workflow](references/ffmpeg-whisper-workflow.md) before performing an edit. It contains the commands, cut-manifest shape, review process, render path, and validation checks.

Use the skill-owned Whisper toolchain, never whichever `whisper-cli` happens to be on `PATH`. On first use, run `scripts/setup-whisper.sh` after the user approves its model download and build. It installs the pinned binary and model in this skill's `.tools/` folder; later edits resolve them with `scripts/resolve-whisper.sh` regardless of the video folder.

## Establish reliable inputs first

- Before analysis, create one explicit target folder for the edit. Put every derived artifact there—the transcript, contact sheets, manifests, reports, logs, and final export. Never place generated files beside or over the source recording.
- Inspect stream metadata, duration, and audio levels before editing. Never overwrite the source.
- Transcribe the complete recording with Whisper when speech cleanup or repetition removal is requested. Treat transcript timestamps as useful evidence, not exact word-cut boundaries unless word-level timing is available.
- A Whisper GPU/Metal initialization failure is not a transcription failure when CPU mode is available. Run the CPU fallback to completion, verify that its SRT/JSON exists, and continue the edit. Do not hand off a partial analysis solely because acceleration is unavailable.
- Use Auto-Editor as a fast pacing baseline. Do not accept its default audio-only cuts wholesale for a coding tutorial; audit its proposed reduction against protected screen activity and explain any material deviation.
- If a required local tool fails, diagnose the failure before substituting or skipping it. Check linkage, hardware backend availability, model files, permissions, and whether the agent sandbox differs from the user's Terminal. Ask the user for a precise command when only their environment can exercise the missing capability.
- OpenCV/Python visual libraries are optional and must never block an edit. Do not probe for or install `cv2` as a prerequisite. Use FFmpeg contact sheets for screen review when needed, then continue to render and verify the MP4.

## Build the edit from multiple signals

Classify each candidate interval using all available evidence:

1. Speech: voice activity and the transcript indicate narration or a meaningful spoken transition.
2. Demonstration: editor, terminal, browser, command output, loading state, or other instructional screen action changes.
3. Idle: no meaningful speech and no instructional visual change.

Only shorten idle intervals by default. Do not cut a segment solely because its audio is quiet, or solely because a whole-frame motion score is low. Quiet narration, static code, terminal output, and a facecam can all defeat those tests.

For screen recordings, compare higher-frequency frames and prioritize the editor/terminal/browser region over the facecam. When a candidate is ambiguous, save a representative contact sheet and inspect it before cutting. Do not extract a full-recording set of individual still frames; contact sheets are a targeted review aid. A static screen may still be instructional if code, output, or a meaningful UI state is being discussed.

Use the transcript to protect explanatory speech ranges. For repeated retakes, retain the strongest delivery: complete explanation, cleanest wording, stable screen context, and no lost demonstration. Remove filler or repeated speech only when the redundancy is clear and the cut has safe source boundaries. Never infer that a transcription hallucination during quiet audio is spoken content.

## Pacing

Aim for a fast-paced tutorial: inspect every calibrated pause of 0.8 seconds or longer. Shorten its idle middle to retain roughly 0.3 seconds of natural pause at a join, unless narration, typing, command execution/output, result inspection, or a meaningful UI transition protects it. Every candidate must be resolved as `cut` or `protected` before final handoff; `uncertain` is a review state, not a final classification. Automated motion analysis only selects candidates for review—it does not establish that an interval is idle. Never trade away narrated instruction, silent typing, command execution, result inspection, or a meaningful UI transition merely to make the timeline shorter.

Before rendering, review contact sheets for the most heavily edited portions and map proposed output-time cuts back to source time. Batch candidates into time regions rather than reviewing one image per pause. Use speech protection and visual review to make the edit fast without mechanically indiscriminate cuts. A large candidate count or unavailable optional library is never a reason to return analysis without rendering: resolve ambiguous candidates as protected, then render the completed edit.

If a user reports a bad region by output timestamp, first map it back to the source timeline, inspect the removal manifest and surrounding source frames, and identify whether the fault came from audio gating, transcript interpretation, visual scoring, or cut merging. Rebuild from the source rather than patching a damaged export.

## Render and hand off

- Trim audio and video from the same source intervals, reset timestamps, and concatenate them together to maintain sync.
- Normalize the final audio and, unless the user specifies otherwise, deliver a YouTube-ready MP4: H.264 High Profile, yuv420p, source frame rate, faststart, and AAC-LC at 48 kHz. For a 1080p/60 screen tutorial, target about 6 Mbps video and 256 kbps audio; preserve different user-requested delivery settings.
- Export a timestamped removal report explaining every source interval and its reason, including transcript-confirmed content cuts.
- Verify the output decodes cleanly; check streams, duration, frame rate, and audio level. State output duration, what was removed, and any deliberate limitations.
