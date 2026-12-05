variable "REGISTRY" {
  default = "local"
}

# Release version, YY.MM.N. N must be unique and increasing across builds,
# including several on the same day; in GitLab CI use $CI_PIPELINE_IID.
# Empty means only the floating ubuntu-<ver> tags are produced, e.g. for
# local builds.
variable "VERSION" {
  default = ""
  validation {
    condition     = VERSION == "" || can(regex("^[0-9]{2}\\.[0-9]{2}\\.[0-9]+$", VERSION))
    error_message = "VERSION must be empty or YY.MM.N, e.g. 26.12.4127."
  }
}

variable "UBUNTU_VERSIONS" {
  default = ["22.04", "26.04"]
}

function "slug" {
  params = [version]
  result = replace(version, ".", "")
}

function "tags" {
  params = [image, ubuntu]
  result = concat(
    ["${REGISTRY}/${image}:ubuntu-${ubuntu}"],
    VERSION == "" ? [] : ["${REGISTRY}/${image}:${VERSION}-ubuntu-${ubuntu}"],
  )
}

group "default" {
  targets = ["base", "pipeline-tools"]
}

# Shared settings every image inherits. Prefixed with _ by convention since
# it isn't meant to be built on its own.
target "_common" {
  contexts = {
    certs = "certs"
  }
  labels = VERSION == "" ? {} : {
    "org.opencontainers.image.version" = VERSION
  }
}

target "base" {
  name     = "base-ubuntu-${slug(ubuntu)}"
  matrix   = { ubuntu = UBUNTU_VERSIONS }
  inherits = ["_common"]
  context  = "images/base"
  args = {
    UBUNTU_VERSION = ubuntu
  }
  tags = tags("base", ubuntu)
}

target "pipeline-tools" {
  name     = "pipeline-tools-ubuntu-${slug(ubuntu)}"
  matrix   = { ubuntu = UBUNTU_VERSIONS }
  inherits = ["_common"]
  context  = "images/pipeline-tools"
  contexts = {
    base = "target:base-ubuntu-${slug(ubuntu)}"
  }
  secret = ["id=GITHUB_TOKEN,env=GITHUB_TOKEN"]
  tags   = tags("pipeline-tools", ubuntu)
}
