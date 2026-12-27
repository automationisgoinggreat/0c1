#!/usr/bin/env bats
# `make test` on an image folder, in a copy of the targets.

setup() {
  cd "$BATS_TEST_TMPDIR"
  cp -r "$BATS_TEST_DIRNAME/../"{Makefile,include,bin} .
  mkdir -p images/one/test
  touch images/one/Dockerfile
  echo '{"version":"1.2","architectures":["amd64"]}' >images/one/build-config.json
}

@test "a folder without tests says so" {
  run make test NAME=one
  [ "$status" -eq 0 ]
  [[ "$output" == *"one has no tests"* ]]
}

@test "the folder's test target gets the image" {
  printf 'test:\n\t@echo "testing $(IMAGE)"\n' >images/one/Makefile
  run make test NAME=one
  [ "$status" -eq 0 ]
  [[ "$output" == *"testing one:1.2"* ]]
}

@test "a failing test fails, beside a test directory and without .PHONY" {
  printf 'test:\n\t@false\n' >images/one/Makefile
  run make test NAME=one
  [ "$status" -ne 0 ]
}
