#!/usr/bin/env bash
# Mac video editing kit for Claude Code.
# Installs the command-line tools the skills need (Homebrew + uv), then fetches each skill repo in
# skills.lock at the exact commit that was reviewed and links its skill folders into ~/.claude/skills.
# Safe to re-run. Never overwrites a skill you already have. Never installs repo hooks or settings.
#
#   bash install.sh              everything
#   KIT_SKIP_TOOLS=1 bash ...    skills only
#   KIT_HEAVY=0 bash ...         skip the large downloads (Blender, PyTorch for shorts, explainroo voice ~1 GB)
set -uo pipefail

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOME_DIR="${KIT_HOME:-$HOME}"
VENDOR="$HOME_DIR/claude-video-kit/vendor"
SKILLS="$HOME_DIR/.claude/skills"
LOG="$HOME_DIR/claude-video-kit/install.log"
HEAVY="${KIT_HEAVY:-1}"
mkdir -p "$VENDOR" "$SKILLS" "$(dirname "$LOG")"
exec > >(tee -a "$LOG") 2>&1

ok=(); skipped=(); failed=()
step() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
note() { printf '   %s\n' "$*"; }

echo "Claude video kit install — $(date)"

# --- 1. Command-line tools -------------------------------------------------------------------
if [ "${KIT_SKIP_TOOLS:-0}" != "1" ]; then
  step "Command-line tools"
  if [ "$(uname -s)" != "Darwin" ]; then
    note "Not macOS: skipping Homebrew tools."
  elif ! command -v brew >/dev/null 2>&1; then
    note "Homebrew is not installed. Install it first (it asks for your Mac password):"
    note '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    note "then run this script again."
    exit 1
  else
    BREW_PKGS=(ffmpeg yt-dlp whisper-cpp node python@3.12 uv imagemagick sox mediainfo tesseract rsync git jq cairo pango pkg-config)
    for p in "${BREW_PKGS[@]}"; do
      if brew list --formula "$p" >/dev/null 2>&1; then note "$p: already installed"
      elif brew install "$p" >/dev/null; then ok+=("brew:$p"); note "$p: installed"
      else failed+=("brew:$p"); note "$p: FAILED"; fi
    done
    if [ "$HEAVY" = "1" ] && ! [ -d /Applications/Blender.app ]; then
      if brew install --cask blender >/dev/null; then ok+=("blender"); else failed+=("blender"); fi
    fi
    # Python tools, each in its own isolated environment.
    for t in mlx-whisper auto-editor manim; do
      if uv tool list 2>/dev/null | grep -q "^$t "; then note "$t: already installed"
      elif uv tool install --python 3.12 "$t" >/dev/null; then ok+=("uv:$t"); note "$t: installed"
      else failed+=("uv:$t"); note "$t: FAILED"; fi
    done
  fi
fi

# --- 2. Skills ---------------------------------------------------------------------------------
fetch_pinned() { # repo sha dest
  local repo="$1" sha="$2" dest="$3"
  if [ -d "$dest/.git" ] && [ "$(git -C "$dest" rev-parse HEAD 2>/dev/null)" = "$sha" ]; then return 0; fi
  rm -rf "$dest" && mkdir -p "$dest" && git -C "$dest" init -q &&
    git -C "$dest" remote add origin "https://github.com/$repo" &&
    git -C "$dest" fetch -q --depth 1 origin "$sha" &&
    git -C "$dest" -c advice.detachedHead=false checkout -q FETCH_HEAD &&
    [ "$(git -C "$dest" rev-parse HEAD)" = "$sha" ]
}

link_skill() { # source_dir name
  local src="$1" name="$2" dst="$SKILLS/$2"
  if [ ! -f "$src/SKILL.md" ]; then failed+=("$name (no SKILL.md)"); return; fi
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then note "$name: already linked"; return; fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    if [ -L "$dst" ] && [[ "$(readlink "$dst")" == "$VENDOR"/* ]]; then rm "$dst"   # our own older link
    else skipped+=("$name (you already have a skill with this name)"); note "$name: SKIPPED, already exists"; return; fi
  fi
  ln -s "$src" "$dst" && ok+=("skill:$name") && note "$name: linked"
}

step "Skills"
while IFS='|' read -r name repo sha license paths; do
  name="$(echo "$name" | xargs)"; [ -z "$name" ] || [[ "$name" == \#* ]] && continue
  repo="$(echo "$repo" | xargs)"; sha="$(echo "$sha" | xargs)"; paths="$(echo "$paths" | sed 's/\[.*\]//' | xargs)"
  if [ "$name" = "premiere" ] && ! ls -d /Applications/Adobe\ Premiere\ Pro* >/dev/null 2>&1; then
    skipped+=("premiere (Premiere Pro not installed)"); continue
  fi
  printf '\n%s (%s @ %s)\n' "$name" "$repo" "${sha:0:12}"
  dest="$VENDOR/$name"
  if ! fetch_pinned "$repo" "$sha" "$dest"; then failed+=("$name (download)"); note "download FAILED"; continue; fi
  if [ "$paths" = "(setup script)" ]; then continue; fi
  IFS=',' read -ra list <<< "$paths"
  for p in "${list[@]}"; do
    p="$(echo "$p" | xargs)"
    if [ "$p" = "." ]; then link_skill "$dest" "$name"; else link_skill "$dest/$p" "$(basename "$p")"; fi
  done
done < "$KIT_DIR/skills.lock"

# --- 3. Per-skill setup ------------------------------------------------------------------------
step "Per-skill setup"
if [ "$(uname -s)" = "Darwin" ] && [ -d "$VENDOR/shorts" ]; then
  if [ "$HEAVY" = "1" ]; then
    # claude-shorts' own scripts: Python venv in ~/.shorts-skill (faster-whisper, PyTorch CPU, mediapipe),
    # then it copies itself to ~/.claude/skills/shorts. Reviewed at the pinned commit.
    if [ -e "$SKILLS/shorts" ]; then note "shorts: already installed"
    elif (cd "$VENDOR/shorts" && bash setup.sh && bash install.sh); then ok+=("skill:shorts")
    else failed+=("shorts setup"); fi
  else skipped+=("shorts (KIT_HEAVY=0)"); fi
fi
if [ "$(uname -s)" = "Darwin" ] && [ -d "$VENDOR/lottie" ] && command -v npm >/dev/null; then
  if (cd "$VENDOR/lottie" && npm install --no-audit --no-fund >/dev/null); then ok+=("lottie player"); else failed+=("lottie npm install"); fi
fi
if [ "$(uname -s)" = "Darwin" ] && [ "$HEAVY" = "1" ] && command -v npx >/dev/null; then
  # Downloads explainroo's free local voice (~860 MB, from npm and Hugging Face).
  if npx --yes explainroo@0.6.2 doctor --fetch; then ok+=("explainroo voice"); else failed+=("explainroo doctor"); fi
fi
if [ -d "$VENDOR/ghost-editor" ] && [ "$(uname -s)" = "Darwin" ]; then
  bash "$VENDOR/ghost-editor/scripts/doctor.sh" || note "ghost-editor doctor reported missing pieces (a free Gemini key is needed for its B-roll checks)."
fi

# --- 4. Keys file ------------------------------------------------------------------------------
ENVF="$HOME_DIR/claude-video-kit/keys.env"
if [ ! -f "$ENVF" ]; then
  cat > "$ENVF" <<'KEYS'
# Optional API keys some skills use. Fill in what you have; leave the rest blank.
GEMINI_API_KEY=        # ghost-editor B-roll checks (free tier is enough) — aistudio.google.com
ELEVENLABS_API_KEY=    # AI voiceover / music (elevenlabs skill, ghost-editor narrator)
KEYS
  chmod 600 "$ENVF"
fi

# --- Summary -----------------------------------------------------------------------------------
step "Summary"
echo "Installed/linked: ${#ok[@]}";  for x in "${ok[@]}"; do echo "  + $x"; done
echo "Skipped: ${#skipped[@]}";      for x in "${skipped[@]}"; do echo "  - $x"; done
echo "Failed: ${#failed[@]}";        for x in "${failed[@]}"; do echo "  ! $x"; done
echo
echo "Skills live in $SKILLS (links into $VENDOR). Restart Claude Code to load them."
echo "Optional keys: $ENVF   Full log: $LOG"
[ ${#failed[@]} -eq 0 ]
