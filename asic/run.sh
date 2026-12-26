#!/usr/bin/env bash
set -euo pipefail
image=ghcr.io/efabless/openlane2:2.3.10
docker pull "$image"
mkdir -p build/overlay
mounts=()
for file in openroad/cts.tcl openroad/repair_design_postgrt.tcl odbpy/diodes.py; do
  target=$(docker run --rm "$image" sh -c "find /nix/store -path '*/openlane/scripts/$file' -print -quit")
  test -n "$target"
  echo "Preparing $target"
  local_file="$PWD/build/overlay/${file##*/}"
  docker run --rm "$image" cat "$target" > "$local_file"
  mounts+=(--docker-mount "$local_file:$target:ro")
done
python asic/prepare.py build/overlay
openlane --docker-no-tty "${mounts[@]}" --dockerized --pdk sky130A --jobs 2 --run-tag layout config.json
