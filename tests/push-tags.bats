#!/usr/bin/env bats
# What 1nf-push-tags refuses, before it talks to any registry.

setup() {
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid
  export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
  PUSH_TAGS="$BATS_TEST_DIRNAME/../bin/1nf-push-tags"

  # A docker that records its arguments in place of the real one.
  mkdir "$BATS_TEST_TMPDIR/path" "$BATS_TEST_TMPDIR/repo"
  printf '#!/bin/sh\necho "{\\"containerimage.descriptor\\":{\\"digest\\":\\"sha256:ccc\\"}}" >"$5"\nshift 5\necho "$@" >"%s/docker-args"\n' "$BATS_TEST_TMPDIR" >"$BATS_TEST_TMPDIR/path/docker"
  chmod +x "$BATS_TEST_TMPDIR/path/docker"
  PATH="$BATS_TEST_TMPDIR/path:$PATH"

  cd "$BATS_TEST_TMPDIR/repo"
  git init -q -b main .
  mkdir -p images/one
  touch images/one/Dockerfile
  echo '{"version":"1.2","architectures":["amd64","arm64"]}' >images/one/build-config.json
  git add -A && git commit -q -m one
  SHA=$(git rev-parse --short=7 HEAD)
  mkdir -p ".digests/one/$SHA"
  echo sha256:aaa >".digests/one/$SHA/amd64"
}

@test "writes no tag while a declared architecture is missing" {
  run "$PUSH_TAGS" images/one registry.invalid/me
  [ "$status" -ne 0 ]
  [ ! -e "$BATS_TEST_TMPDIR/docker-args" ]
}

@test "writes three tags over both architectures in one call" {
  echo sha256:bbb >".digests/one/$SHA/arm64"
  run "$PUSH_TAGS" images/one registry.invalid/me
  [ "$status" -eq 0 ]
  r=registry.invalid/me/one
  [ "$(cat "$BATS_TEST_TMPDIR/docker-args")" = "--tag $r:1.2 --tag $r:1.2-$SHA --tag $r:latest $r@sha256:aaa $r@sha256:bbb" ]
  [ "$(cat ".digests/one/$SHA/tagged")" = sha256:ccc ]
}

@test "does not take the digests of an earlier commit" {
  echo sha256:bbb >".digests/one/$SHA/arm64"
  git commit -q --allow-empty -m two
  run "$PUSH_TAGS" images/one registry.invalid/me
  [ "$status" -ne 0 ]
  [ ! -e "$BATS_TEST_TMPDIR/docker-args" ]
}

@test "refuses a folder with uncommitted changes" {
  echo sha256:bbb >".digests/one/$SHA/arm64"
  echo x >images/one/Dockerfile
  run "$PUSH_TAGS" images/one registry.invalid/me
  [ "$status" -ne 0 ]
  [ ! -e "$BATS_TEST_TMPDIR/docker-args" ]
}

@test "refuses without a registry" {
  run "$PUSH_TAGS" images/one ""
  [ "$status" -ne 0 ]
}
