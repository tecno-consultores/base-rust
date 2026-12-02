variable "IMAGE_NAME" {
  default = "sinfallas/base-rust"
}

variable "BUILD_DATE" {
  default = ""
}

variable "HOST_PLATFORM" {
  default = "linux/amd64"
}

variable "PLATFORMS" {
  default = "linux/arm64,linux/amd64"
}

group "default" {
  targets = ["validate"]
}

target "_common" {
  context    = "."
  dockerfile = "Dockerfile-stable"
  pull       = true
  args = {
    BUILD_DATE = BUILD_DATE != "" ? BUILD_DATE : timestamp()
  }
}

target "validate" {
  inherits  = ["_common"]
  platforms = [HOST_PLATFORM]
  tags      = ["${IMAGE_NAME}:validate-stable"]
  output    = ["type=docker,compression=uncompressed"]
}

target "validate-arm64" {
  inherits  = ["_common"]
  platforms = ["linux/arm64"]
  tags      = ["${IMAGE_NAME}:validate-arm64-stable"]
  output    = ["type=docker,compression=uncompressed"]
}

target "release" {
  inherits  = ["_common"]
  platforms = split(",", PLATFORMS)
  tags = [
    "${IMAGE_NAME}:stable",
    "${IMAGE_NAME}:latest",
  ]
}
