# Image library

Shared base images built with `docker buildx bake`.

## Layout

- `docker-bake.hcl` defines the targets. `_common` holds settings every image inherits; `base` uses a matrix to produce one image per Ubuntu release.
- `images/<name>/Dockerfile` holds one Dockerfile per image family, parameterized by build args.
- `certs/` holds the public CA certificates to trust. It's passed to builds as the named context `certs`, so Dockerfiles use `COPY --from=certs`.
- `images/pipeline-tools/` builds on `base` (via the named context `base = "target:base-ubuntu-…"`) and bakes in tools pinned in its `mise.toml`, so CI jobs never download anything at runtime.
- `ca/` holds the demo root CA script and private key. The key is gitignored and never part of a build context.

## Usage

```sh
./ca/gen-root-ca.sh                    # once; writes ca/root-ca.key and certs/root-ca.crt
docker buildx bake --print             # show the resolved build plan
docker buildx bake                     # build everything in the default group
docker buildx bake base-ubuntu-2604    # build a single target
REGISTRY=ghcr.io/me docker buildx bake # change the tag prefix
VERSION=26.12.1 docker buildx bake       # also tag a release version
GITHUB_TOKEN=$(gh auth token) docker buildx bake  # avoid GitHub API rate limits during mise install
```

Check that the CA is trusted:

```sh
docker run --rm local/base:ubuntu-26.04 ls -l /etc/ssl/certs/root-ca.pem
```

Check that pipeline-tools works without network access:

```sh
docker run --rm --network none local/pipeline-tools:ubuntu-26.04 terraform version
```

## Versioning

Images use calendar versions, `YY.MM.N`, e.g. `26.12.4127`. `N` must be unique and increasing across builds, including several on the same day. Pass it as `VERSION`; bake rejects anything else. In GitLab CI, use the pipeline's project-scoped ID, which is unique and increasing:

```sh
VERSION="$(date -u +%y.%m).${CI_PIPELINE_IID}" docker buildx bake
```

Each build produces two tags per image:

- `<image>:<VERSION>-ubuntu-<ver>`, e.g. `pipeline-tools:26.12.4127-ubuntu-26.04`, which never moves. Projects should pin this one.
- `<image>:ubuntu-<ver>`, which always points to the newest build.

The Ubuntu suffix sits after a `-` so tools like Renovate treat it as a compatibility marker and only propose upgrades within the same Ubuntu line. Without `VERSION`, only the floating tags are produced. The version is also recorded in the `org.opencontainers.image.version` label. The month keeps its leading zero, so versions aren't strict semver (`26.01.N` is invalid semver); Renovate's Docker versioning handles them fine.

## Adding a pipeline tool

Add it to `images/pipeline-tools/mise.toml` with an exact version, then rebuild. Exact versions keep rebuilds from silently picking up new releases. At runtime the image sets `MISE_OFFLINE=1`: a project's `mise.toml` can use fuzzy versions or `latest`, but they must match a version installed in the image, or the job fails instead of downloading.
