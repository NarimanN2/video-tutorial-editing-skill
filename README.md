# Video Tutorial Editing Skill

This skill helps plan and edit video tutorials. It was made mainly for my personal use when editing coding tutorials, but it can also support general video editing. Adapt it to fit your needs. [Watch this video](https://youtu.be/9MnjpCWdON4) to see how it works.

## Setup

Clone this repository, then create a symlink to `SKILL.md` in the skills directory for your tool. Replace `/path/to/video-tutorial-editing-skill` with the full path to this repository.

For Claude Code:

```bash
mkdir -p ~/.claude/skills/video-tutorial-editing
ln -s /path/to/video-tutorial-editing-skill/SKILL.md ~/.claude/skills/video-tutorial-editing/SKILL.md
```

For Codex:

```bash
mkdir -p ~/.codex/skills/video-tutorial-editing
ln -s /path/to/video-tutorial-editing-skill/SKILL.md ~/.codex/skills/video-tutorial-editing/SKILL.md
```

## Usage

From the folder containing the recording, invoke the skill and pass the file:

Claude Code:

```text
/video-tutorial-editing Edit recording.mp4
```

Codex:

```text
$video-tutorial-editing Edit recording.mp4
```

Replace `recording.mp4` with your video's path and add any specific editing instructions to the prompt.
