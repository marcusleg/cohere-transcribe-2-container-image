# syntax=docker/dockerfile:1

# A CPU-only CrispASR server with Cohere Transcribe 2 Nano baked in, so the
# container needs no network access at run time. CrispASR publishes release
# tarballs but no CPU container image.
ARG CRISPASR_VERSION=0.8.60

FROM docker.io/library/debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0 AS fetch
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

# CrispASR publishes no checksum file for its Linux tarballs, so the tarball
# is pinned to the SHA-256 GitHub records for the release asset.
ARG CRISPASR_VERSION
ARG CRISPASR_SHA256=f1b5c0d8908a40c2ac7671c1bd8cdae185edd303148fecbd167bd8cefdc874ef
RUN set -eu; \
    archive=crispasr-linux-x86_64.tar.gz; \
    cd /tmp; \
    curl -fsSL --retry 3 -o "$archive" \
        "https://github.com/CrispStrobe/CrispASR/releases/download/v${CRISPASR_VERSION}/$archive"; \
    echo "$CRISPASR_SHA256  $archive" | sha256sum -c -; \
    mkdir /opt/crispasr; \
    tar -xzf "$archive" -C /opt/crispasr --strip-components=1; \
    rm /opt/crispasr/crispasr-quantize; \
    /opt/crispasr/crispasr --version

# The model is pinned to a Hugging Face commit and its LFS SHA-256.
ARG MODEL_REPO=cstr/cohere-transcribe-2.0-nano-GGUF
ARG MODEL_REVISION=e6ea048e799a67d0d41085ccb48d72f34a6aaecb
ARG MODEL_FILE=cohere-transcribe-2-nano-q8_0.gguf
ARG MODEL_SHA256=190d17c4cc5eb57cea55d4b8dae41ec1c033c6f7e8a7bd1efcd526d0cc4e9037
RUN set -eu; \
    mkdir /models; \
    curl -fsSL --retry 3 -o "/models/$MODEL_FILE" \
        "https://huggingface.co/$MODEL_REPO/resolve/$MODEL_REVISION/$MODEL_FILE"; \
    echo "$MODEL_SHA256  /models/$MODEL_FILE" | sha256sum -c -

FROM docker.io/library/debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0
COPY --from=fetch /opt/crispasr /opt/crispasr
COPY --from=fetch /models /models
RUN ln -s /opt/crispasr/crispasr /usr/local/bin/crispasr
ENV HOME=/tmp
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/crispasr"]
CMD ["--server", "--host", "0.0.0.0", "--port", "8080", "--language", "auto", \
     "--model", "/models/cohere-transcribe-2-nano-q8_0.gguf"]
