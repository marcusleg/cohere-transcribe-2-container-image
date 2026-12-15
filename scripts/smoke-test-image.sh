#!/usr/bin/env bash
# Starts the image, waits for the server to report healthy, checks that it
# loaded the Cohere model, and transcribes a second of silence.
# Usage: scripts/smoke-test-image.sh IMAGE
set -euo pipefail

image=${1:?usage: $0 IMAGE}
engine=${CONTAINER_ENGINE:-docker}
name=cohere-transcribe-smoke-test-$$
wav=$(mktemp --suffix=.wav)

cleanup() {
    "$engine" logs "$name" 2>&1 | tail -n 20 || true
    "$engine" rm -f "$name" >/dev/null 2>&1 || true
    rm -f "$wav"
}
trap cleanup EXIT

"$engine" run --detach --name "$name" --publish 127.0.0.1:18080:8080 "$image" >/dev/null

for _ in $(seq 1 60); do
    if curl -fsS http://127.0.0.1:18080/health >/dev/null 2>&1; then
        break
    fi
    sleep 2
done
curl -fsS http://127.0.0.1:18080/health | tee /dev/stderr | grep -q cohere_v2
echo

python3 - "$wav" <<'PY'
import sys, wave
w = wave.open(sys.argv[1], "wb")
w.setnchannels(1); w.setsampwidth(2); w.setframerate(16000)
w.writeframes(b"\0\0" * 16000)
w.close()
PY
curl -fsS http://127.0.0.1:18080/v1/audio/transcriptions -F model=cohere -F file=@"$wav" \
    | tee /dev/stderr | grep -q '"text"'
echo
echo "smoke test passed"
