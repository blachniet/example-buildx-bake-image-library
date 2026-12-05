# syntax=docker/dockerfile:1
ARG UBUNTU_VERSION=22.04

# Tag, not digest, on purpose: rebuilds pick up Ubuntu security updates.
FROM ubuntu:${UBUNTU_VERSION}

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# "certs" is a named build context supplied by docker-bake.hcl.
COPY --from=certs *.crt /usr/local/share/ca-certificates/
RUN update-ca-certificates
