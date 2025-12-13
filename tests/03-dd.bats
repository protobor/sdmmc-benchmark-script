#!/usr/bin/env bats

setup () {
	export MICROSD_LIBRARY=1
	. ./microsd-benchmarks.sh
}

@test "parse_dd_macos" {
  local max_output avg_output
  run bats_pipe cat "dumps/dd-macos.out" \| parse_dd_stderr

  [ "$status" -eq 0 ]

  max_output="$(echo "$output" | grep Max)"
  avg_output="$(echo "$output" | grep Avg)"

  [[ "$max_output" =~ "88064" ]]
  [[ "$avg_output" =~ "74242" ]]
}

@test "parse_dd_linux" {
  local max_output avg_output
  run bats_pipe cat "dumps/dd-linux.out" \| parse_dd_stderr

  [ "$status" -eq 0 ]
  # echo "$output" >&3

  max_output="$(echo "$output" | grep Max)"
  avg_output="$(echo "$output" | grep Avg)"

  [[ "$max_output" =~ "176160768" ]]
  [[ "$avg_output" =~ "174711766" ]]
}
