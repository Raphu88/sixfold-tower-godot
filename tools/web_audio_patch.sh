#!/usr/bin/env bash
# Godot 4.3's web build copies a sound's whole buffer every time it plays one
# (library_godot_audio.js Sample.getAudioBuffer -> _duplicateAudioBuffer): a
# busy fight makes megabytes of garbage a second, and the browser's clean-up
# pauses show as stutter (worst in Firefox). One buffer can be shared by every
# playing copy, so this makes each play use the stored buffer (the same fix
# Godot itself made later, godotengine/godot#124857).
# Usage: tools/web_audio_patch.sh build/web/index.js
set -euo pipefail
f="$1"
old='getAudioBuffer(){return this._duplicateAudioBuffer()}'
new='getAudioBuffer(){return this._audioBuffer}'
if ! grep -qF "$old" "$f"; then
	echo "web_audio_patch: the copying code wasn't found in $f (a new Godot version?)" >&2
	exit 1
fi
sed -i "s/getAudioBuffer(){return this\._duplicateAudioBuffer()}/getAudioBuffer(){return this._audioBuffer}/" "$f"
grep -qF "$new" "$f"
echo "web_audio_patch: $f now shares sound buffers"
