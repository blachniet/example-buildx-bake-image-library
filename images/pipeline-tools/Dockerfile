# syntax=docker/dockerfile:1

# "base" is a named build context supplied by docker-bake.hcl.
FROM base

ARG MISE_VERSION=v2026.12.3

# /etc/mise/config.toml is mise's system-wide config, so the tools apply in
# any working directory. Shims on PATH make them usable from non-interactive
# shells like GitLab job scripts, where `mise activate` never runs.
ENV MISE_DATA_DIR=/opt/mise \
    PATH=/opt/mise/shims:$PATH

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      curl \
      gettext-base \
      git \
      make \
      openssh-client \
      unzip \
      xz-utils \
      zip \
 && rm -rf /var/lib/apt/lists/*

ARG MISE_SHA256_AMD64=81d651c94870c76e34958b41ddf9b8ff5fa7aec0bd0a496b2c141c1d1cb75640
ARG MISE_SHA256_ARM64=6bb0706a6a4b227ea8e8994b160e7ee9659ebc5c2d1105c5eb28f9300fa5cdec
ARG TARGETARCH

RUN case "${TARGETARCH}" in \
      amd64) arch=x64; sha="${MISE_SHA256_AMD64}" ;; \
      arm64) arch=arm64; sha="${MISE_SHA256_ARM64}" ;; \
      *) echo "unsupported arch: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
 && curl -fsSL -o /usr/local/bin/mise \
      "https://github.com/jdx/mise/releases/download/${MISE_VERSION}/mise-${MISE_VERSION}-linux-${arch}" \
 && echo "${sha}  /usr/local/bin/mise" | sha256sum -c - \
 && chmod 755 /usr/local/bin/mise

COPY mise.toml /etc/mise/config.toml

# GITHUB_TOKEN is optional; it avoids GitHub API rate limits during install.
RUN --mount=type=secret,id=GITHUB_TOKEN,env=GITHUB_TOKEN \
    mise install \
 && mise reshim \
 && mise cache clear

# Cache and state live in /tmp so the shims work for any UID, including
# users without a writable home directory.
ENV MISE_OFFLINE=1 \
    MISE_CACHE_DIR=/tmp/mise/cache \
    MISE_STATE_DIR=/tmp/mise/state
