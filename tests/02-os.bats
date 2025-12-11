#!/usr/bin/env bats

setup () {
	export MICROSD_LIBRARY=1
	. ./microsd-benchmarks.sh
}

@test "get_sysinfo_macos" {
  if [[ $OS_SUFFIX != "macos" ]]; then
    skip "Unsupported OS"
  fi

  run get_sysinfo_macos

  [ "$status" -eq 0 ]
  [[ "$output" =~ "OS Version: macOS" ]]
  [[ "$output" =~ "Kernel: Darwin" ]]
}

@test "get_sysinfo_linux arm" {
  if [[ $OS_SUFFIX != "linux" ]]; then
    skip "Unsupported OS"
  fi

  if ! [[ $ARCH_SUFFIX =~ "arm" ]]; then
    skip "Unsupported architecture"
  fi

  run get_sysinfo_linux

  [ "$status" -eq 0 ]
  [[ "$output" =~ "Board family:" ]]
  [[ "$output" =~ "Kernel: 6." ]] # I hope it's > 6
}

@test "get_sysinfo_linux x86_64" {
  if [[ $OS_SUFFIX != "linux" ]]; then
    skip "Unsupported OS"
  fi

  if ! [[ $ARCH_SUFFIX =~ "x86_64" ]]; then
    skip "Unsupported architecture"
  fi

  run get_sysinfo_linux

  [ "$status" -eq 0 ]
  [[ "$output" =~ "CPU model:" ]]
  [[ "$output" =~ "Kernel: 6." ]] # I hope it's > 6
}
