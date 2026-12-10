#!/bin/zsh
# Install a pinned, Metal-enabled whisper.cpp toolchain owned by this skill.
set -euo pipefail

script_dir=${0:A:h}
skill_dir=${script_dir:h}
tools_dir="$skill_dir/.tools"
source_dir="$tools_dir/whisper.cpp"
build_dir="$tools_dir/whisper-metal-build"
model_dir="$tools_dir/models"
model="$model_dir/ggml-base.en.bin"
whisper_bin="$build_dir/bin/whisper-cli"
revision="aba02defd6bb6ff5de63721c21e3456645c153e2"

for dependency in git cmake curl ffmpeg; do
  command -v "$dependency" >/dev/null || {
    print -u2 "Missing required command: $dependency"
    exit 1
  }
done

mkdir -p "$tools_dir" "$model_dir"

if [[ ! -d "$source_dir/.git" ]]; then
  git clone https://github.com/ggml-org/whisper.cpp.git "$source_dir"
fi
git -C "$source_dir" fetch --quiet origin "$revision"
git -C "$source_dir" checkout --quiet --detach "$revision"

if [[ ! -x "$whisper_bin" ]]; then
  cmake -S "$source_dir" -B "$build_dir" \
    -DCMAKE_BUILD_TYPE=Release \
    -DGGML_METAL=ON \
    -DGGML_METAL_EMBED_LIBRARY=ON
  cmake --build "$build_dir" --config Release --parallel
fi

if [[ ! -s "$model" ]]; then
  curl -L --fail --retry 3 -o "$model" \
    https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-base.en.bin
fi

probe_base=$(mktemp "${TMPDIR:-/tmp}/video-tutorial-whisper-probe.XXXXXX")
rm -f "$probe_base"
probe="$probe_base.wav"
trap 'rm -f "$probe"' EXIT
ffmpeg -y -v error -f lavfi -i anullsrc=r=16000:cl=mono -t 1 -c:a pcm_s16le "$probe"
"$whisper_bin" -m "$model" -f "$probe" -d 1000 -l en -nt >/dev/null

print "WHISPER_CLI=$whisper_bin"
print "WHISPER_MODEL=$model"
