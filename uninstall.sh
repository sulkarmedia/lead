#!/usr/bin/env bash
# Removes the skill links this kit created (and only those). Tools installed with Homebrew/uv stay.
HOME_DIR="${KIT_HOME:-$HOME}"; VENDOR="$HOME_DIR/claude-video-kit/vendor"
for l in "$HOME_DIR"/.claude/skills/*; do
  [ -L "$l" ] && [[ "$(readlink "$l")" == "$VENDOR"/* ]] && rm "$l" && echo "removed $(basename "$l")"
done
echo "Skill links removed. Delete $HOME_DIR/claude-video-kit to remove the downloads too."
echo "claude-shorts installed itself as a copy: remove $HOME_DIR/.claude/skills/shorts and ~/.shorts-skill if you want it gone."
