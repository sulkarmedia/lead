# Mac video editing kit for Claude Code

A curated set of open-source video skills for Claude Code, plus the command-line tools they need, installed with one script on an Apple-silicon Mac.

## Install

In Terminal on the Mac:

```bash
git clone -b mac-video-kit https://github.com/sulkarmedia/lead.git ~/claude-video-kit-src
bash ~/claude-video-kit-src/install.sh
```

- Needs Homebrew (https://brew.sh). If it's missing, the script stops and prints the one-line Homebrew install command, which asks for your Mac password.
- Takes roughly 30–60 minutes and about 10 GB, most of it Blender, PyTorch for the shorts skill, and explainroo's local voice. `KIT_HEAVY=0 bash ~/claude-video-kit-src/install.sh` skips those three.
- Safe to run again. It never overwrites a skill you already have; those show as "Skipped" in the summary.
- Restart Claude Code afterwards so it loads the new skills.
- To remove the skills: `bash ~/claude-video-kit-src/uninstall.sh`.

## What it installs

**Tools** (Homebrew and uv): ffmpeg, yt-dlp, whisper-cpp, mlx-whisper (fast transcription on Apple silicon), auto-editor (silence cutting), Node, Python 3.12, ImageMagick, SoX, MediaInfo, Tesseract, Manim, Blender.

**Skills** (each pinned to the exact commit that was read before adding it; see `skills.lock`):

| Repo | What it's for | Skills |
|---|---|---|
| [kurbaitaev/ghost-editor](https://github.com/kurbaitaev/ghost-editor) | Raw talking-head phone recording → finished, cut, captioned video | 1 |
| [AgriciDaniel/claude-shorts](https://github.com/AgriciDaniel/claude-shorts) | Long video → vertical shorts with captions | 1 |
| [heygen-com/hyperframes](https://github.com/heygen-com/hyperframes) | HTML-to-video editor: launch films, explainers, captions, ~450 ready-made blocks, rebuild any video as an editable project | 8 |
| [remotion-dev/skills](https://github.com/remotion-dev/skills) | Remotion's official skills: React-based video, captions, rendering | 10 |
| [charlie947/motion-graphics-skills](https://github.com/charlie947/motion-graphics-skills) | Branded motion graphics: launch videos, promos, animated charts, reels export, Vox-style explainers | 13 |
| [vincentsch/explainroo](https://github.com/vincentsch/explainroo) | Explainer and product-demo films with a free local voice | 1 |
| [diffusionstudio/lottie](https://github.com/diffusionstudio/lottie) | Lottie animations (logos, icons, UI motion) | 1 |
| [adithya-s-k/manim_skill](https://github.com/adithya-s-k/manim_skill) | 3Blue1Brown-style math/diagram animation | 2 |
| [digitalsamba/agent-video-toolkit](https://github.com/digitalsamba/agent-video-toolkit) | ElevenLabs voiceover/music, browser screen recording, video design rules | 3 |
| [hetpatel-11/Adobe_Premiere_Pro_MCP](https://github.com/hetpatel-11/Adobe_Premiere_Pro_MCP) | Drive Adobe Premiere Pro (only installed if Premiere is on the Mac; its bridge plugin needs a manual step in Premiere) | 1 |

FFmpeg editing itself is covered by the ffmpeg skill already in your Claude account, so the kit doesn't add a second one.

## Before using these commercially

- **Remotion** is free for individuals and companies of up to 3 people; larger companies need a paid Remotion company license. See https://www.remotion.dev/docs/license (a $25/seat/month "Creators" option exists).
- **HyperFrames** offers to send a usage note to HeyGen before its first render; Claude asks you first and you can say no.
- Left out on purpose: `claude-video-effects` (license says strictly non-commercial), `video-editor-skills` for DaVinci (CC BY-NC, non-commercial), OpenMontage (flagged "caution" in the security review of the awesome list), and several hundred other repos that overlap these. Every installed skill's description loads into every Claude Code session, so more is not better.

## Optional keys

`~/claude-video-kit/keys.env` is created for you:

- `GEMINI_API_KEY`: ghost-editor's B-roll checks (the free tier is enough). Get one at aistudio.google.com.
- `ELEVENLABS_API_KEY`: AI voiceover and music.

Everything else runs locally with no account.

## How the skills are chosen

Starting point: [awesome-claude-video-skills](https://github.com/zhuyansen/awesome-claude-video-skills), 641 repos each security-graded. Picks were limited to repos graded safe, with a commercial-friendly license, covering distinct jobs (editing real footage, shorts, motion graphics, explainers, animation, voice). Each repo's skills, install scripts and hook settings were read at the pinned commit. Only skill folders are linked into `~/.claude/skills`; no repo hooks, settings or plugins are installed.
