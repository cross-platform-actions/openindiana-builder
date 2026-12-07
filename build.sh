#!/usr/bin/env sh

set -eux

OS_VERSION="$1"; shift
ARCHITECTURE="$1"; shift

# One artifact per image, holding a RAW `disk.img`, the same bundle as the
# NetBSD builder produces, so the action needs one code path for both. -19
# --long=27 is the knee of the size/speed curve, and a 128 MiB window is zstd's
# default decompression limit, so the consumer needs no --long to unpack.
bundle_image() {
  raw="output/openindiana-$OS_VERSION-$ARCHITECTURE.img"
  bundle="output/openindiana-$OS_VERSION-$ARCHITECTURE.tar.zst"

  ls -ls "$raw"

  # GNU tar, as BSD tar has no --sparse. Through a file rather than a pipe, so
  # a failing tar stops the script before the image is deleted below.
  tar_command=$(command -v gtar || echo tar)

  "$tar_command" --sparse --transform 's|.*|disk.img|' -C output \
    -cf output/bundle.tar "$(basename "$raw")"
  zstd -19 --long=27 -T0 --rm -o "$bundle" -f output/bundle.tar

  rm "$raw"
  ls -l "$bundle"
}

packer init .

packer build \
  -var os_version="$OS_VERSION" \
  -var-file "var_files/common.pkrvars.hcl" \
  -var-file "var_files/$ARCHITECTURE.pkrvars.hcl" \
  -var-file "var_files/$OS_VERSION/common.pkrvars.hcl" \
  -var-file "var_files/$OS_VERSION/$ARCHITECTURE.pkrvars.hcl" \
  "$@" \
  main.pkr.hcl

bundle_image
