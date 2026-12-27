#!/usr/bin/env bats

setup() {
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid
  export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
  MATRIX="$BATS_TEST_DIRNAME/../bin/1nf-matrix"
  cd "$BATS_TEST_TMPDIR"
  git init -q -b main .
  image one '["amd64"]'
  image two '["amd64","arm64"]'
}

image() {
  mkdir -p "images/$1"
  touch "images/$1/Dockerfile"
  echo "{\"version\":\"1\",\"architectures\":$2}" >"images/$1/build-config.json"
  git add -A && git commit -q -m "$1"
}

@test "one leg per image and declared architecture" {
  run "$MATRIX" ""
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = 'images=["one","two"]' ]
  [ "${lines[1]}" = 'legs=[{"name":"one","arch":"amd64"},{"name":"two","arch":"amd64"},{"name":"two","arch":"arm64"}]' ]
}

@test "only what changed, and empty lists when nothing did" {
  run "$MATRIX" HEAD^
  [ "${lines[0]}" = 'images=["two"]' ]
  run "$MATRIX" HEAD
  [ "$status" -eq 0 ]
  [ "$output" = $'images=[]\nlegs=[]' ]
}

@test "fails on a folder name that is no image name" {
  image 'x$(id)' '["amd64"]'
  run "$MATRIX" HEAD^
  [ "$status" -ne 0 ]
}

@test "fails on an unknown architecture" {
  image three '["riscv64"]'
  run "$MATRIX" HEAD^
  [ "$status" -ne 0 ]
}
