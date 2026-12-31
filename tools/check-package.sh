#!/bin/sh
set -eu
# Isolated throwaway root; model Vellum's preinstalled dependencies.
docker run --rm -v "$PWD/dist:/pkg:ro" alpine:3.20 sh -ec '
  apk verify --allow-untrusted /pkg/*.apk
  apk index --allow-untrusted -o /tmp/index.tar.gz /pkg/*.apk
  tar -Oxzf /tmp/index.tar.gz APKINDEX | grep -Fx "D:appload rmpp"
  dir=/home/root/xovi/exthome/appload/nudgewick
  mkdir -p "${dir%/*}"
  apk add --no-network --allow-untrusted --virtual appload
  apk add --no-network --allow-untrusted --virtual rmpp
  apk add --no-network --allow-untrusted /pkg/*.apk
  for f in manifest.json resources.rcc icon.png; do cmp /pkg/nudgewick/$f "$dir/$f"; done
  apk del --no-network nudgewick
  test ! -e "$dir/resources.rcc"
'
