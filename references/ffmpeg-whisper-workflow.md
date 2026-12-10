# FFmpeg, Auto-Editor, and Whisper workflow

Use this workflow for a screen-recorded coding tutorial. Work from the original source at every stage; never cut an existing export. Each invocation must build a fresh candidate audit, cut manifest, and render from that source. A prior export, transcript, manifest, or matching source hash may be used only as comparison evidence; never reuse it as the final deliverable unless the user explicitly asks to resume or review that exact edit.

## 1. Preflight and tools

Set paths rather than relying on a working-directory convention. Create one explicit target folder and write every derived artifact there; do not put outputs beside the source recording. If the requested target already contains an edit, create a new uniquely named target unless the user explicitly asks to resume it:

```zsh
video="/absolute/path/recording.mp4"
target="/absolute/path/recording-edited"
work="$target"
mkdir -p "$target/transcript"

ffprobe -v error \
  -show_entries format=duration:stream=index,codec_name,codec_type,width,height,r_frame_rate \
  -of default=noprint_wrappers=1 "$video"

ffmpeg -hide_banner -i "$video" -map 0:a:0 -af volumedetect -f null -
auto-editor "$video" --edit audio --margin 0.2s --smooth 1s,0.1s --stats --no-open --no-cache
```

Use `$target` for the final MP4, transcript, contact sheets, manifests, reports, and logs throughout this workflow.

Auto-Editor's `--stats` is a pacing baseline, not a final timeline. Audit its proposed reduction against the transcript and screen activity rather than accepting it wholesale. If the final edit retains materially more time, record why the retained material is protected: narration, typing, command/output activity, UI transition, or deliberate instructional pause.

If Auto-Editor or Whisper fails, inspect the failure before proceeding: binary linkage, downloaded model path, GPU backend, and whether a sandbox lacks the user's Terminal hardware access. Do not silently replace a failed requested tool with a different workflow.

## 2. Transcribe and detect pause candidates

Resolve the skill-owned binary and model before creating the transcript. On first use, ask the user before running `scripts/setup-whisper.sh`, which downloads the model and builds a pinned Metal-enabled Whisper.cpp under the skill's `.tools/` directory. Later runs must use `scripts/resolve-whisper.sh`; never use `whisper-cli` from `PATH`, infer tools from the current folder, or copy/download a model into the edit target. Record the resolved paths in `$work/tooling.txt`.

Create a mono 16 kHz WAV for Whisper.cpp:

```zsh
eval "$(/absolute/path/to/video-tutorial-editing/scripts/resolve-whisper.sh)"
print -r -- "whisper_cli=$WHISPER_CLI\nwhisper_model=$WHISPER_MODEL" > "$work/tooling.txt"

ffmpeg -y -hide_banner -i "$video" -map 0:a:0 -ac 1 -ar 16000 \
  -c:a pcm_s16le "$work/whisper.wav"

"$WHISPER_CLI" -m "$WHISPER_MODEL" -f "$work/whisper.wav" \
  -l en -t 8 -oj -osrt -of "$work/transcript/recording" --no-prints
```

The setup script performs a real one-second Metal probe before it declares the toolchain ready. If a later GPU run fails, use `"$WHISPER_CLI" -ng` with the same resolved model and complete the transcript; do not switch to another binary or treat the model as missing.

Create audio pause candidates at a *calibrated* noise threshold. Start with `-45 dB`, then compare the candidates with the transcript and source. Do not hard-code a threshold from a different recording.

```zsh
ffmpeg -hide_banner -i "$video" -map 0:a:0 \
  -af "silencedetect=noise=-45dB:d=0.8" -f null - 2> "$work/silence.log"
```

The transcript is evidence for speech ranges and repeated takes; it is not proof that every wide subtitle cue has continuous speech. Whisper can span a pause or hallucinate short acknowledgement words over quiet audio. Treat every calibrated pause of 0.8 seconds or longer as a pacing candidate; visual review determines whether it is protected or idle.

## 3. Make a source-timestamp cut manifest

Record every intended cut in a manifest before rendering. Use source time, not export time.

```csv
start,end,kind,reason,evidence,confidence,protected_visual
1241.680,1265.280,content,earlier duplicate take,later complete explanation in SRT,high,no
1313.392,1319.759,idle,no speech and no instructional change,source contact sheet,high,no
```

Each candidate must be classified before cutting. Maintain a candidate audit that records every calibrated pause as `cut` or `protected`, including evidence for protected intervals. The removal manifest records only actual cuts. `uncertain` is a temporary review state: inspect it more closely and resolve it before final handoff.

| Classification | Action |
|---|---|
| Narration or explanation | Keep. Whisper protects the interval; never cut it only because RMS is low. |
| Demonstration: typing, command execution/output, browser/UI transition, loading result | Keep or shorten only after visual review proves it is dead time. |
| Idle pause | Cut its middle and retain about 0.3 seconds across the join, including for short pauses. |
| Clear duplicate/restart | Compare both takes and retain the best version: complete wording, clearest delivery, and intact screen context. Cut the other take only when no instruction is lost. |
| Ambiguous | Review frames and transcript; keep it if confidence is not high. Do not cut automatically. |

Never let a silent interval cut through a protected speech range. Merge overlapping planned cuts before rendering. Do not merge across retained instructional speech just because the visual-motion score is low. A pause that is merely short is not protected by default; protect it only when the transcript or screen evidence establishes instructional value. Automated frame-difference or motion scoring is a triage signal only; it cannot by itself classify an interval as idle or protected.

## 4. Review the screen, not just a global motion score

Whole-frame 1 fps differences are insufficient for coding tutorials: a static editor, terminal output, or facecam can have low motion while instruction continues. FFmpeg is the required review tool. OpenCV/Python image libraries are optional: never probe for, install, or make `cv2` a prerequisite. If they are unavailable, create the FFmpeg contact sheets below and continue.

Make a contact sheet for every ambiguous candidate and for the densest cut region. This helper samples twice per second and creates a 5 by 4 sheet. Do not create one JPEG per pause or per source frame: that is slower to review, wastes storage, and is not a contact sheet.

```zsh
"/absolute/path/to/video-tutorial-editing/scripts/contact-sheet.sh" \
  "$video" 1200 40 "$work/source-20m-contact.jpg"
```

To focus on a coding region and exclude a right-side facecam, add a crop before scaling:

```zsh
ffmpeg -y -ss 1200 -t 40 -i "$video" \
  -vf "fps=1/2,crop=iw*0.78:ih:0:0,scale=480:-2,tile=5x4:padding=4:margin=4" \
  -frames:v 1 -update 1 "$work/source-20m-code-contact.jpg"
```

Look for code changes, cursor/terminal input, command output, page state changes, and loading completion. Batch nearby candidates into a shared source-time region/contact sheet; do not require one manual frame extraction per candidate. A low score is only a review trigger, never sufficient evidence to cut. If a batch remains ambiguous, mark its candidates protected and proceed to render; do not return an unfinished analysis.

If the user reports a bad time in an export, map export time back through the retained source ranges from the manifest, then inspect the source contact sheet and surrounding transcript. Rebuild the output from source after correcting the manifest.

## 5. Render from retained source ranges

Generate a filter graph from the retained source intervals. For each interval, trim video and audio from the same timestamps, reset PTS, then concatenate all pairs. Apply loudness normalization after concatenation.

Example filter graph for two retained intervals:

```text
[0:v]trim=start=0:end=30,setpts=PTS-STARTPTS[v0];
[0:a]atrim=start=0:end=30,asetpts=PTS-STARTPTS[a0];
[0:v]trim=start=35:end=90,setpts=PTS-STARTPTS[v1];
[0:a]atrim=start=35:end=90,asetpts=PTS-STARTPTS[a1];
[v0][a0][v1][a1]concat=n=2:v=1:a=1[vc][ac];
[vc]format=yuv420p[v];
[ac]loudnorm=I=-16:TP=-1.5:LRA=11,aresample=48000[a]
```

For FFmpeg builds without `-filter_complex_script`, load the graph into a shell variable:

```zsh
graph=$(<"$work/timeline.ffgraph")
ffmpeg -y -hide_banner -i "$video" -filter_complex "$graph" \
  -map '[v]' -map '[a]' \
  -c:v libx264 -profile:v high -pix_fmt yuv420p -preset medium \
  -b:v 6M -maxrate 8M -bufsize 12M -g 120 \
  -c:a aac -ar 48000 -b:a 256k \
  -movflags +faststart "$work/edited.mp4"
```

This is the default YouTube-ready delivery profile for 1080p/60 screen tutorials: H.264 High Profile, 4:2:0, 60 fps, 6 Mbps target video, and AAC-LC at 48 kHz. Use the source frame rate and scale the bitrate appropriately for other resolutions or when the user requests a different delivery target. Use VideoToolbox only after a short encode probe succeeds. If it cannot create a compression session in the execution environment, fall back to `libx264`; do not claim hardware acceleration was used.

## 6. Verify and report

```zsh
ffprobe -v error \
  -show_entries format=duration,size:stream=index,codec_name,codec_type,avg_frame_rate \
  -of default=noprint_wrappers=1 "$work/edited.mp4"

ffmpeg -v error -i "$work/edited.mp4" -f null -
ffmpeg -hide_banner -i "$work/edited.mp4" -map 0:a:0 -af volumedetect -f null -

# Pace audit: use the same calibrated threshold as the source analysis.
ffmpeg -hide_banner -i "$work/edited.mp4" -map 0:a:0 \
  -af "silencedetect=noise=-45dB:d=0.8" -f null - 2> "$work/edited-silence.log"
```

Deliver the MP4, the source-timestamp removal report, the candidate audit, and the transcript. State the output duration, total time removed, normalization target, and any content cuts. Report the count and total duration of remaining pauses at or above 0.8 seconds, and identify every remaining pause longer than 1.2 seconds as protected or deliberately retained. Do not call an export complete, conservative, or ready for handoff when any candidate remains unclassified; continue review and render from the original source. A partial analysis is not a final result when the source is decodable and CPU transcription is viable. Keep the original intact.
