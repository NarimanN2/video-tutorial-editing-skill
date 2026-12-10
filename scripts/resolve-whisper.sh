#!/bin/zsh
# Print the self-managed Whisper executable and model, or explain how to create them.
set -euo pipefail

script_dir=${0:A:h}
skill_dir=${script_dir:h}
whisper_bin="$skill_dir/.tools/whisper-metal-build/bin/whisper-cli"
model="$skill_dir/.tools/models/ggml-base.en.bin"

if [[ ! -x "$whisper_bin" || ! -s "$model" ]]; then
  print -u2 "The video-tutorial-editing Whisper toolchain is not installed. Run: $script_dir/setup-whisper.sh"
  exit 1
fi

print "WHISPER_CLI=$whisper_bin"
print "WHISPER_MODEL=$model"
