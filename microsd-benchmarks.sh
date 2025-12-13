#!/bin/bash

# microSD card benchmark script.
#
# Script originated from a Jeff Geerling's script
# http://www.pidramble.com/wiki/benchmarks/microsd-cards
# https://github.com/geerlingguy/raspberry-pi-dramble/
#
# Usage:
#   # Run it locally.
#   $ sudo ./microsd-benchmarks.sh
#
#   # Never run anything like this:
#   $ curl https://raw.githubusercontent.com/protobor/sdmmc-benchmark-script/main/benchmarks/microsd-benchmarks.sh | sudo bash
#
# Author: Jeff Geerling, 2016 (last updated 2020)
# Author: Ivan Bach, 2025

UNAME_ARCH="$(uname -m)"
OS_SUFFIX=""
case "$(uname -s)" in
    Linux*)  OS_SUFFIX="linux" ;;
    Darwin*) OS_SUFFIX="macos"  ;;
    *)       echo "Unsupported OS: $(uname -s)" >&2; return 1 ;;
esac

exec_os() {
    local FN_NAME="$1"
    shift  # Remove the function name from arguments, leaving only params

    local FULL_FN_NAME="${FN_NAME}_${OS_SUFFIX}"
    if declare -f "$FULL_FN_NAME" > /dev/null; then
        "$FULL_FN_NAME" "$@"  # Call the OS-specific function with all params
    else
        echo "Function $FULL_FN_NAME not defined" >&2
        return 1
    fi
}


if [[ -z MICROSD_LIBRARY ]] ; then

	printf "\n"
	printf "Raspberry Pi Dramble microSD benchmarks\n"

	if [[ -z "$SUDO_USER" ]]; then
	  NO_SUDO=""
	  USER_HOME_PATH="$HOME"
	else
	  NO_SUDO="sudo -u ${SUDO_USER}"
	  USER_HOME_PATH="$(sudo getent passwd "$SUDO_USER" | cut -d: -f6)"
	fi

	TEST_DIR="${1:-${USER_HOME_PATH}}"

	if [[ ! -d "$TEST_DIR" ]] || [[ ! -w "$TEST_DIR" ]] ; then
	  echo "Test dir ${TEST_DIR} should exist and be writable" >&2
	  exit 1;
	fi
fi

get_device_num_linux () {

	DFP=($(df -P "$TEST_DIR" 2>/dev/null | tail -n 1))

  if [[ "${DFP[0]}" =~ ^\/dev\/mmcblk([[:digit:]]+) ]] ; then
    MMC_DEVICE_NUM="${BASH_REMATCH[1]}"
  fi

  if [[ -z "${MMC_DEVICE_NUM}" ]] ; then
    echo "Please provide a test folder on a SD/MMC device." >&2
    exit 2;
  fi

  echo "SD/MMC device: /dev/mmcblk${MMC_DEVICE_NUM}"
  printf "\n"

}

prepare_linux () {

	# Install dependencies.
	if [[ ! "$(sudo which hdparm)" ]]; then
	  printf "Installing hdparm...\n"
	  sudo apt-get install -y hdparm
	  printf "Install complete!\n\n"
	fi
	if [[ "$(uname -m)" == "x86_64" && ! "$(sudo which dmidecode)" ]]; then
	  printf "Installing dmidecode...\n"
	  sudo apt-get install -y dmidecode
	  printf "Install complete!\n\n"
	fi
	if [[ ! "$(which curl)" ]]; then
	  printf "Installing curl...\n"
	  sudo apt-get install -y curl
	  printf "Install complete!\n\n"
	fi
	if [[ ! "$(which make)" ]]; then
	  printf "Installing build tools...\n"
	  sudo apt-get install -y build-essential
	  printf "Install complete!\n\n"
	fi
	if [[ ! "$(which mmc)" ]]; then
	  printf "Installing mmc-utils...\n"
	  sudo apt-get install -y mmc-utils
	  printf "Install complete!\n\n"
	fi

	IOZONE_INSTALL_PATH=$USER_HOME_PATH
	IOZONE_SITE_PATH=$(curl 'https://www.iozone.org/' 2>/dev/null | grep 'Latest tarball' | cut -d '"' -f 2)
	if [[ $IOZONE_SITE_PATH =~ src\/current\/(iozone3_[[:digit:]]+)\.tar ]] ; then
		IOZONE_VERSION="${BASH_REMATCH[1]}"
	else
		IOZONE_VERSION=iozone3_508
	fi

	cd $IOZONE_INSTALL_PATH

	# Download and build iozone.
	if [ ! -f $IOZONE_INSTALL_PATH/$IOZONE_VERSION/src/current/iozone ]; then
	  printf "Installing iozone...\n"
	  $NO_SUDO curl "http://www.iozone.org/src/current/$IOZONE_VERSION.tar" | $NO_SUDO tar -x
	  cd $IOZONE_VERSION/src/current

	  case "$UNAME_ARCH" in
	    x86_64)
	        IOZONE_TARGET="linux-AMD64"
	        ;;
	    arm*|aarch64)
	        # Matches arm, arm64, armv7l, aarch64, etc.
	        IOZONE_TARGET="linux-arm"
	        ;;
		*)
			echo "Unknown platform $UNAME_ARCH" >&2
			exit 3;
			;;
	  esac
	  $NO_SUDO make --quiet $IOZONE_TARGET
	  printf "Install complete!\n\n"
	else
	  cd $IOZONE_VERSION/src/current
	fi


}

map_sd_speed() {
  # linux src: https://github.com/torvalds/linux/blob/master/drivers/mmc/core/debugfs.c#L122
  local speed="$1"
  case "$speed" in
    "NormalSpeed"|"0 (legacy)") echo "DefaultSpeed" ;;
    "HighSpeed"  |"1 (mmc high-speed)"|"2 (sd high-speed)") echo "HighSpeed" ;;
    "UHS: SDR12" |"3 (sd uhs SDR12)")  echo "UHS-I SDR12" ;;
    "UHS: SDR25" |"4 (sd uhs SDR25)")  echo "UHS-I SDR25" ;;
    "UHS: SDR50" |"5 (sd uhs SDR50)")  echo "UHS-I SDR50" ;;
    "UHS: SDR104"|"6 (sd uhs SDR104)") echo "UHS-I SDR104" ;;
    "UHS: DDR50" |"7 (sd uhs DDR50)")  echo "UHS-I DDR50" ;;
    "UHS: DDR50" |"8 (mmc DDR52)")  echo "MMC DDR52" ;;
    "UHS-II"|"UHSII") echo "UHS-II" ;;
    "9 (mmc HS200)") echo "MMC HS200" ;;
    "10 (mmc HS400)"|"10 (mmc HS400 enhanced strobe)") echo "MMC HS400" ;;
    *) echo "Unknown or unsupported speed class: $speed" ;;
  esac
}

present_permil_as_float () {
    local NUM="$1"
    printf -v FRACT_PART "%03d" $((NUM % 1000))
    local INT_PART=$((NUM / 1000))
    echo "${INT_PART}.${FRACT_PART}"
}

get_val_by_key () {
	local key="$1"
	local data="$2"
	local line val escaped_key

	escaped_key="${key//(/\\(}"
	escaped_key="${escaped_key//)/\\)}"

	line="$(echo "$data" | grep -E '^'"$key"':|"'"$escaped_key"'"' | head -n 1)"

	val="$(echo "${line#*[=:]}" | xargs)"

	echo "$val"
}

get_sdmmc_os_slot_data_macos () {
	ioreg -r -d 1 -w 0 -c AppleSDXCSlot | grep -e '^      "'
}

get_sdmmc_os_card_data_macos () {
	ioreg -r -d 1 -w 0 -c IOPortTransportStateSD | grep -e '^      "' | grep -v '"Metadata"'
}

get_sdmmc_info_macos () {
	local IOREG_SDSLOT_DATA="$1"
	local IOREG_SDSLOT_CARD_DATA="$(echo "$IOREG_SDSLOT_DATA" | grep '"Card Characteristics" =' | tr ',{}' '\n')"
	local IOREG_SDCARD_DATA="$2"

	# From Slot Data (Parent)
	local CLOCK_MHZ=$(get_val_by_key "Calculated Clock Frequency (MHz)" "$IOREG_SDSLOT_DATA")
	local VOLT_MV=$(get_val_by_key "Bus Voltage" "$IOREG_SDSLOT_DATA")
	local BUS_WIDTH=$(get_val_by_key "Bus Width" "$IOREG_SDSLOT_DATA")
	local TIMING=$(get_val_by_key "Speed Mode" "$IOREG_SDSLOT_DATA")

  # From Card Data (Child/Dictionary)
  local SIZE_BLOCKS=$(get_val_by_key "Block Count" "$IOREG_SDSLOT_CARD_DATA")

  local TYPE=$(get_val_by_key "Card Type Description" "$IOREG_SDCARD_DATA")
  local MAN_ID=$(get_val_by_key "Manufacturer ID" "$IOREG_SDCARD_DATA")
  local OEM_ID=$(get_val_by_key "Application ID" "$IOREG_SDCARD_DATA")
  local PROD=$(get_val_by_key "Product Name" "$IOREG_SDCARD_DATA")
  local REV=$(get_val_by_key "Product Revision Level" "$IOREG_SDCARD_DATA")
  local DATE=$(get_val_by_key "Manufacture Date" "$IOREG_SDCARD_DATA")
  local SERIAL=$(get_val_by_key "Serial Number" "$IOREG_SDCARD_DATA")

	# --- Calculations (Optional Shell Arithmetic) ---
	# Check if values exist to avoid math errors
	if [[ -n "$VOLT_MV" ]]; then VOLT_V=$(echo "scale=2; $VOLT_MV/1000" | bc); fi

	# --- Output Result ---
	echo "Clock (MHz): ${CLOCK_MHZ:-Unknown}"
	# it should be 1.8V for UHS-I, but macOS reporting 3.3V
	# echo "VDD (V): ${VOLT_V:-Unknown}"
	echo "Bus width (bits): ${BUS_WIDTH}"
	echo "Timing spec: $( map_sd_speed "${TIMING}" )"
	echo
	echo "Type: ${TYPE}"
	echo "Product: '${PROD}' ${REV}"
	echo "Serial number: $(printf "0x%x" $(($SERIAL & 0xffffffff)))"
	echo "Manufacturer: $(printf "0x%x" "$MAN_ID") $(printf "0x%x" "$OEM_ID")"
	echo "Manufacturing date: ${DATE}"
	echo
	echo "Size (512 byte blocks): ${SIZE_BLOCKS}"
	echo "Size (GB): $(present_permil_as_float $(( $SIZE_BLOCKS * 512 / ( 1000**2 ) )))"
	echo "Size (GiB): $(present_permil_as_float $(( $SIZE_BLOCKS * 512 / ( 1024**3 / 1000 ) )))"
}


get_card_capacity_type () {
  local SIZE_GB="$1"

	if [ $SIZE_GB -le 2 ]; then
    echo "SDSC"
  elif [ $SIZE_GB -le 32 ]; then
    echo "SDHC"
  elif [ $SIZE_GB -le 2048 ]; then
    echo "SDXC"
  else
    echo "SDUC"
  fi
}

get_sdmmc_os_slot_data_linux () {
  sudo cat /sys/kernel/debug/mmc${MMC_DEVICE_NUM}/ios
}

get_sdmmc_os_card_data_linux () {
	cd /sys/block/mmcblk${MMC_DEVICE_NUM}/
	echo -e "Product: '$(cat device/name)' $(( $(cat device/hwrev) )).$(( $(cat device/fwrev) ))\nSerial number: $(cat device/serial)\nManufacturer: $( printf '0x%x' $(( $(cat device/manfid) )) ) $(cat device/oemid)\nManufacturing date: $(cat device/date | cut -d '/' -f 2)-$(cat device/date | cut -d '/' -f 1)\n\nSize (512 byte blocks): $(cat size)"
}


get_sdmmc_info_linux () {
	local SDSLOT_DATA="$1"
	local SDCARD_DATA="$2"
	# Card information
	# sudo udevadm info -a -n /dev/mmcblk0

	local CLOCK_HZ="$(get_val_by_key "actual clock" "$SDSLOT_DATA")"
	local CLOCK_MHZ="$(( ${CLOCK_HZ% *} / 1000**2 ))"
	local VOLT_MV=$(get_val_by_key "vdd" "$SDSLOT_DATA")
	local BUS_WIDTH=$(get_val_by_key "bus width" "$SDSLOT_DATA")
	local TIMING=$(get_val_by_key "timing spec" "$SDSLOT_DATA")

	echo "Clock (MHz): ${CLOCK_MHZ:-Unknown}"
	# it should be 1.8V for UHS-I, but macOS reporting 3.3V
	# echo "VDD (V): ${VOLT_V:-Unknown}"
	echo "Bus width (bits): $( echo "${BUS_WIDTH##*(}" | cut -d ' ' -f 1)"
	# possible source: https://github.com/torvalds/linux/blob/master/include/linux/mmc/host.h#L55
	echo "Timing spec: $( map_sd_speed "${TIMING}" )"
	echo


	local SIZE_BLOCKS="$(echo "$SDCARD_DATA" | grep -e '^Size' | cut -d ':' -f 2 | xargs)"
	# Convert sectors to GB (sectors * 512 bytes / 1024^3)
	# $(lsblk -bno SIZE /dev/mmcblk${MMC_DEVICE_NUM})
	# cat /sys/block/mmcblk0/queue/logical_block_size
	# echo "Size blocks: ${SIZE_BLOCKS}"
	echo "Type: $(get_card_capacity_type $(( $SIZE_BLOCKS * 512 / ( 1000**3 ) )) )"
	echo "$SDCARD_DATA"
	echo "Size (GB): $(present_permil_as_float $(( $SIZE_BLOCKS * 512 / ( 1000**2 ) )))"
	echo "Size (GiB): $(present_permil_as_float $(( $SIZE_BLOCKS * 512 / ( 1024**3 / 1000 ) )))"

	# sudo cat /sys/kernel/debug/mmc${MMC_DEVICE_NUM}/ios

	# echo

	# MMC_CID_OUT="$(sudo mmc cid read /sys/block/mmcblk${MMC_DEVICE_NUM}/device/)"
	# FACTORY_DATE_LABEL="manufacturing date:"
	# echo "$MMC_CID_OUTPUT" | grep -v "$FACTORY_DATE_LABEL"

	# FACTORY_DATE="$(echo "$MMC_CID_OUTPUT" | grep "$FACTORY_DATE_LABEL" | cut -d ': ' -f 2)"
	# echo "$FACTORY_DATE_LABEL $(convert_date "$FACTORY_DATE")"

	# printf "\n"

}


# Functions
kb_to_mb () {
  num="$1"
  int=$(( num / 1024 ))
  rem=$(( num % 1024 ))
  frac=$(( (rem * 1000) / 1024 ))
  echo "$(printf "%d.%03d" "$int" "$frac")"
}

get_sysinfo_macos () {
  local HW_INFO="$(system_profiler SPHardwareDataType 2>/dev/null)"
  local SW_INFO="$(system_profiler SPSoftwareDataType 2>/dev/null)"

  local OS_VER="$(echo "$SW_INFO" | awk -F': ' '/System Version/ {print $2}')"
  local KERNEL="$(echo "$SW_INFO" | awk -F': ' '/Kernel Version/ {print $2}')"
  local ARCH="$(uname -m)"
  local FAMILY="$(echo "$HW_INFO" | awk -F': ' '/(Chip|Processor Name)/ {print $2}')"
  local BOARD_ID="$(echo "$HW_INFO" | awk -F': ' '/Model Identifier/ {print $2}')"
  local PRODUCT_NAME="$(ioreg -rc IOPlatformDevice -k product-name | grep 'product-name' | cut -d '"' -f 4)"

  # Print Report
  echo "OS Version: $OS_VER"
  echo "Kernel: $KERNEL"
  echo "Architecture: $ARCH"
  echo "Board family: $FAMILY"
  echo "Board ID: $BOARD_ID"
  echo "Product name: $PRODUCT_NAME"
}

get_sysinfo_linux () {
	# System information
	local ARMBIAN_VARS=()
	if [[ -f /etc/armbian-release ]]; then
		ARMBIAN_VARS=($( . /etc/armbian-release; echo "$ARCH" "$LINUXFAMILY" "$BOARD"))
	fi
	local BOARD_ARCH="${ARMBIAN_VARS[0]:-$UNAME_ARCH}" # armv7l, aarch64…
	local COMPAT_ARRAY=()
	local DT_COMPATIBLE_PATH="/proc/device-tree/compatible"
	if [[ -f "$DT_COMPATIBLE_PATH" ]] ; then
	  local FIRST_COMPATIBLE="$(cut -d $'\0' -f1 "$DT_COMPATIBLE_PATH")"
		IFS=',' COMPAT_ARRAY=($FIRST_COMPATIBLE)
	fi
	local BOARD_FAMILY="${ARMBIAN_VARS[1]:-${COMPAT_ARRAY[0]}}"
	local BOARD_ID="${ARMBIAN_VARS[2]:-${COMPAT_ARRAY[1]}}"
	local DT_MODEL_PATH="/proc/device-tree/model"
	local PRODUCT_NAME="Unknown"
	if [[ -f "$DT_MODEL_PATH" ]] ; then
		PRODUCT_NAME="$(cat "$DT_MODEL_PATH")"
	fi
	# It's complicated for ARM, RISC-V: https://github.com/Dr-Noob/cpufetch/issues/173 https://github.com/Dr-Noob/cpufetch/issues/176
	if [[ "$UNAME_ARCH" == "x86_64" ]]; then
	  PRODUCT_NAME="$(sudo dmidecode -s system-product-name)"
		BOARD_ID="$(sudo dmidecode -s baseboard-product-name)"
		CPU_MODEL="$(cat /proc/cpuinfo | grep 'model name' | head -n 1 | cut -d ':' -f 2 | xargs)"
	fi

	echo "Kernel: $(uname -r)"
	echo "Architecture: ${BOARD_ARCH}"
	if [[ -n "$CPU_MODEL" ]] ; then
		echo "CPU model: ${CPU_MODEL}"
	fi
	if [[ -n "$BOARD_FAMILY" ]] ; then
		echo "Board family: ${BOARD_FAMILY}"
	fi
	if [[ -n "$BOARD_ID" ]] ; then
		echo "Board id: ${BOARD_ID}"
	fi
	echo "Product name: ${PRODUCT_NAME}"
	echo

}

parse_dd_stderr () {
  local prev_bytes=0 current_bytes=0 bytes_per_sec=0
  local max_throughput=0 total_throughput=0 count=1 last_line=0

  # -d $'\r' tells read to stop at carriage returns
  while IFS= read -r -d $'\r' line_r || [[ -n "$line_r" ]]; do

    # echo "Parsed: $line_r"
    while IFS= read -r -d $'\n' line_n; do
      if [[ -z "$line_n" ]]; then continue; fi
      if ! [[ "$line_n" =~ "/s" ]]; then continue; fi
      clear_line="$(echo "${line_n%%s, *}" | xargs)"
      if [[ "$clear_line" == *")" ]]; then clear_line="${clear_line%% secs*}"; fi
      current_bytes="${clear_line%% *}"
      seconds_passed="${clear_line##* }"
      [[ -z "$current_bytes" || ! "$current_bytes" =~ ^[0-9]+$ ]] && continue

      if [[ "$line_r" != "$line_n" && "$seconds_passed" == *"."* ]]; then
        last_line=1
      fi

      if [[ $prev_bytes -gt 0 ]]; then
        bytes_per_sec=$((current_bytes - prev_bytes))
        # It would be wrong for the last line, but since report take less than a second,
        # I assume it should not affect `max_throughput`
        [[ $bytes_per_sec -gt $max_throughput ]] && max_throughput=$bytes_per_sec
        # total_throughput=$((total_throughput + bytes_per_sec))
        count=$((count + 1))
      #else
        # first read is usually misleading, speed may be too high
      fi

      prev_bytes=$current_bytes
    done <<< "$line_r"
  done

  echo "Max sequential write throughput (bytes/s): $max_throughput"
  echo "Avg sequential write throughput (bytes/s): $(awk -v bytes="$current_bytes" -v time="$seconds_passed" 'BEGIN {printf "%.0f", bytes / time}')"
}

run_benchmarks () {

	# printf "Running hdparm test...\n"
	HDPARM_RESULT="$(sudo hdparm -t "/dev/mmcblk${MMC_DEVICE_NUM}" | tail -n 1 | cut -d "=" -f 2 | xargs)"
	echo "sequential read (hdparm): ${HDPARM_RESULT}"
	printf "\n"

	# printf "Running dd test...\n\n"
	DD_RESULT="$($NO_SUDO dd if=/dev/zero iflag=fullblock of="${TEST_FILE}" oflag=direct bs=8k count=50k conv=fsync 2>&1 | tail -n 1 | cut -d "," -f 4 | xargs)"
	echo "sequential write (dd): ${DD_RESULT}"
	rm -f "${TEST_FILE}"
	printf "\n"

	# printf "Running iozone test...\n"
	# 102400 4 13466 12664 19606 19641 19561 10017 iozone test complete.
	IOZONE_RESULT=($($NO_SUDO ./iozone -e -I -a -s 100M -r 4k -i 0 -i 1 -i 2 -f "${TEST_FILE}" | tail -n 3 | cut -d "," -f 4 | xargs))
	echo "random read (iozone 4K): $(kb_to_mb "${IOZONE_RESULT[6]}") MB/s"
	echo "random write (iozone 4K): $(kb_to_mb "${IOZONE_RESULT[7]}") MB/s"
	IOZONE_IOPS_RESULT=($($NO_SUDO ./iozone -e -I -a -s 100M -r 4k -i 0 -i 1 -i 2 -O -f "${TEST_FILE}" | tail -n 3 | cut -d "," -f 4 | xargs))
	echo "random read (iozone 4K): ${IOZONE_IOPS_RESULT[6]} iops"
	echo "random write (iozone 4K): ${IOZONE_IOPS_RESULT[7]} iops"

	printf "\n"

	# printf "microSD card benchmark complete!\n\n"
}

if [[ -z MICROSD_LIBRARY ]] ; then
	SLOT_DATA="${TEST_SLOT_DATA:-$(exec_os get_sdmmc_os_slot_data)}"

	CARD_DATA="${TEST_CARD_DATA:-$(exec_os get_sdmmc_os_card_data)}"

	echo "$(exec_os get_sdmmc_info "$SLOT_DATA" "$CARD_DATA")"

# if [[ -n NO_BENCH ]] ; then
		# exit 0
# fi

fi
