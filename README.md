# cohere-transcribe-2-container-image

A CPU-only container image of [CrispASR](https://github.com/CrispStrobe/CrispASR)'s server, with
[Cohere Transcribe 2 Nano](https://huggingface.co/CohereLabs/cohere-transcribe-2.0-nano) baked in
as the [q8_0 GGUF](https://huggingface.co/cstr/cohere-transcribe-2.0-nano-GGUF). Neither CrispASR
nor Cohere publishes a CPU image.

The image needs no network access at run time. It serves OpenAI's `/v1/audio/transcriptions` on
port 8080 and runs as UID 65532. `GET /health` answers 503 while the model loads and 200 once it
is ready. The server ignores the request's `model` field.

```sh
podman run --rm -p 8080:8080 ghcr.io/marcusleg/cohere-transcribe-2-container-image:0.8.60
curl http://127.0.0.1:8080/v1/audio/transcriptions -F model=cohere -F file=@command.wav
```

The model knows 14 languages, German and English among them. It detects the spoken language when
the request has no `language`, or an empty one. Any other value is only a hint: the model can
still transcribe in the language it hears, so a German clip sent with `language=en` comes back in
German.

## Contents

| | Pinned by |
|---|---|
| CrispASR CPU release for linux/x86_64 (AVX2) | `CRISPASR_VERSION` and `CRISPASR_SHA256` |
| `cohere-transcribe-2-nano-q8_0.gguf` | `MODEL_REVISION` (Hugging Face commit) and `MODEL_SHA256` |
| Debian trixie-slim | digest |

CrispASR publishes no checksum file for its Linux tarballs; `CRISPASR_SHA256` is the digest GitHub
records for the release asset (`gh release view v<version> -R CrispStrobe/CrispASR --json assets`).

Dependabot keeps the base image digest and the workflow actions current. It does not track
`CRISPASR_VERSION` or the model pins; bump those by hand.

## Releasing

Push a tag that names the `CRISPASR_VERSION` in the `Containerfile`, such as `v0.8.60`. A rebuild
of the same version (a new model or base image) adds a suffix, such as `v0.8.60-2`. The release
workflow smoke-tests the image and publishes
`ghcr.io/marcusleg/cohere-transcribe-2-container-image:<version>`.

```sh
scripts/smoke-test-image.sh <image>   # CONTAINER_ENGINE=podman to use podman
```

## Licenses

The files in this repository are MIT-licensed. CrispASR is MIT-licensed; its license and
third-party notices ship in the image under `/opt/crispasr`. Cohere Transcribe 2 Nano is
licensed under Apache-2.0.
