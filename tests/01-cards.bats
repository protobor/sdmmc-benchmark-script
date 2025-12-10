#!/usr/bin/env bats

setup () {
	export MICROSD_LIBRARY=1
	load ../microsd-benchmarks.sh
	# load 'test_helper/bats-support/load'
 #  load 'test_helper/bats-assert/load'

  # export TEST_SLOT_DATA="$(cat "../dumps/ioreg-Samsung-HS-1GB-AppleSDXCSlot-dump.txt")"
  # export TEST_CARD_DATA="$(cat "../dumps/ioreg-Samsung-HS-1GB-IOPortTransportStateSD-dump.txt")"
  # exec_os get_sdmmc_info "$TEST_SLOT_DATA" "$TEST_CARD_DATA"

}

@test "get_sdmmc_info_macos Samsung-HS-1GB" {
  export TEST_SLOT_DATA="$(cat "dumps/ioreg-Samsung-HS-1GB-AppleSDXCSlot-dump.txt")"
  export TEST_CARD_DATA="$(cat "dumps/ioreg-Samsung-HS-1GB-IOPortTransportStateSD-dump.txt")"
  run get_sdmmc_info_macos "$TEST_SLOT_DATA" "$TEST_CARD_DATA"
  # run bash -c 'NO_BENCH=1 ../microsd-benchmarks.sh'
  [ "$status" -eq 0 ]
  [[ "$output" = "$(cat "dumps/fixture-Samsung-HS-1GB.txt")" ]]
}

@test "get_sdmmc_info_macos Samsung-UHS-128GB" {
  export TEST_SLOT_DATA="$(cat "dumps/ioreg-Samsung-UHS-128GB-AppleSDXCSlot-dump.txt")"
  export TEST_CARD_DATA="$(cat "dumps/ioreg-Samsung-UHS-128GB-IOPortTransportStateSD-dump.txt")"
  run get_sdmmc_info_macos "$TEST_SLOT_DATA" "$TEST_CARD_DATA"
  # run bash -c 'NO_BENCH=1 ../microsd-benchmarks.sh'
  [ "$status" -eq 0 ]
  [[ "$output" = "$(cat "dumps/fixture-Samsung-UHS-128GB.txt")" ]]
}

@test "get_sdmmc_info_macos Samsung-UHS-512GB" {
  export TEST_SLOT_DATA="$(cat "dumps/ioreg-Samsung-UHS-512GB-AppleSDXCSlot-dump.txt")"
  export TEST_CARD_DATA="$(cat "dumps/ioreg-Samsung-UHS-512GB-IOPortTransportStateSD-dump.txt")"
  run get_sdmmc_info_macos "$TEST_SLOT_DATA" "$TEST_CARD_DATA"
  # run bash -c 'NO_BENCH=1 ../microsd-benchmarks.sh'
  [ "$status" -eq 0 ]
  [[ "$output" = "$(cat "dumps/fixture-Samsung-UHS-512GB.txt")" ]]
}

@test "get_sdmmc_info_linux Samsung-HS-1GB" {
  export TEST_SLOT_DATA="$(cat "dumps/linux-Samsung-HS-1GB-ios.txt")"
  export TEST_CARD_DATA="$(cat "dumps/linux-Samsung-HS-1GB-block-device.txt")"
  run get_sdmmc_info_linux "$TEST_SLOT_DATA" "$TEST_CARD_DATA"
  # run bash -c 'NO_BENCH=1 ../microsd-benchmarks.sh'
  # echo "$output" >&3
  # echo "$(diff <(printf "%s" "$output") dumps/fixture-Samsung-HS-1GB.txt)" >&3
  [ "$status" -eq 0 ]
  [[ "$output" = "$(cat "dumps/fixture-Samsung-HS-1GB.txt")" ]]
}

@test "get_sdmmc_info_linux Samsung-UHS-128GB" {
  export TEST_SLOT_DATA="$(cat "dumps/linux-Samsung-UHS-128GB-ios.txt")"
  export TEST_CARD_DATA="$(cat "dumps/linux-Samsung-UHS-128GB-block-device.txt")"
  run get_sdmmc_info_linux "$TEST_SLOT_DATA" "$TEST_CARD_DATA"
  [ "$status" -eq 0 ]
  [[ "$output" = "$(cat "dumps/fixture-Samsung-UHS-128GB.txt")" ]]
}

@test "get_sdmmc_info_linux Samsung-UHS-512GB" {
  export TEST_SLOT_DATA="$(cat "dumps/linux-Samsung-UHS-512GB-ios.txt")"
  export TEST_CARD_DATA="$(cat "dumps/linux-Samsung-UHS-512GB-block-device.txt")"
  run get_sdmmc_info_linux "$TEST_SLOT_DATA" "$TEST_CARD_DATA"
  [ "$status" -eq 0 ]
  [[ "$output" = "$(cat "dumps/fixture-Samsung-UHS-512GB.txt")" ]]
}
