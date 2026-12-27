#!/usr/bin/env bats

setup() {
  CHANGED="$BATS_TEST_DIRNAME/../bin/1nf-changed-images"
  export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
  export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.invalid
  export GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.invalid
  cd "$BATS_TEST_TMPDIR"
  git init -q -b main .
  mkdir -p images/one/tests images/two images/one-more
  touch images/one/Dockerfile images/one/tests/a images/two/Dockerfile images/one-more/Dockerfile
  commit
  BASE=$(git rev-parse HEAD)
}

commit() { git add -A && git commit -q -m change; }

@test "prints only the folder that changed" {
  echo x >images/one/Dockerfile && commit
  run "$CHANGED" "$BASE" HEAD
  [ "$status" -eq 0 ]
  [ "$output" = one ]
}

@test "a change to a nested file counts, over several commits" {
  echo x >images/one/tests/a && commit
  echo x >images/two/new && commit
  run "$CHANGED" "$BASE" HEAD
  [ "$output" = $'one\ntwo' ]
}

@test "prints nothing when only files outside the folders changed" {
  echo x >README.md && echo x >images/README.md && commit
  run "$CHANGED" "$BASE" HEAD
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "prints a new folder and leaves out a deleted one" {
  git mv images/two images/three && commit
  run "$CHANGED" "$BASE" HEAD
  [ "$status" -eq 0 ]
  [ "$output" = three ]
}

@test "prints every folder when the first commit is unknown" {
  for base in "" 0000000000000000000000000000000000000000 1234567890123456789012345678901234567890; do
    run "$CHANGED" "$base" HEAD
    [ "$status" -eq 0 ]
    [ "$output" = $'one\none-more\ntwo' ]
  done
}

@test "works from a subdirectory" {
  echo x >images/two/Dockerfile && commit
  cd images/one
  run "$CHANGED" "$BASE" HEAD
  [ "$output" = two ]
}

@test "fails when the second commit is unknown" {
  run "$CHANGED" "$BASE" nonsense
  [ "$status" -ne 0 ]
}
