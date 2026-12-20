#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=../config/build.env
source "$ROOT_DIR/config/build.env"

iso_path="$ROOT_DIR/output/$ISO_BASENAME"
report_dir="$ROOT_DIR/build/test/${SMOKE_BOOT_MEDIA:-optical}"
if [[ ${SMOKE_FIRMWARE:-bios} != bios ]]; then
  report_dir="$ROOT_DIR/build/test/${SMOKE_FIRMWARE}-${SMOKE_BOOT_MEDIA:-optical}"
fi
report_dir=${SMOKE_REPORT_DIR:-$report_dir}
log_path="$report_dir/smoke-boot.log"
timeout_seconds=${SMOKE_TIMEOUT:-300}
memory=${SMOKE_MEMORY:-2048}
cpus=${SMOKE_CPUS:-2}
boot_media=${SMOKE_BOOT_MEDIA:-optical}
qemu_pid=''
serial_dir=$(mktemp -d /tmp/kilimanjaro-smoke-XXXXXX)

cleanup() {
  if [[ -n "$qemu_pid" ]] && kill -0 "$qemu_pid" 2>/dev/null; then
    kill "$qemu_pid" 2>/dev/null || true
    wait "$qemu_pid" 2>/dev/null || true
  fi
  rm -f -- "$serial_dir/serial.sock" "$serial_dir/OVMF_VARS.fd"
  rmdir -- "$serial_dir" 2>/dev/null || true
}
trap cleanup EXIT INT TERM

command -v qemu-system-x86_64 >/dev/null 2>&1 || {
  printf 'FAIL: qemu-system-x86_64 is required for the VM smoke test\n' >&2
  exit 1
}
for artifact in "$iso_path"; do
  [[ -f "$artifact" ]] || {
    printf 'FAIL: missing build artifact: %s\n' "$artifact" >&2
    printf 'Run make container-iso before the smoke test.\n' >&2
    exit 1
  }
done

case "$boot_media" in
  optical) media_options=(-cdrom "$iso_path" -boot order=d) ;;
  usb)
    media_options=(-device qemu-xhci
      -drive "if=none,id=liveusb,format=raw,readonly=on,file=$iso_path"
      -device usb-storage,drive=liveusb,bootindex=1 -boot menu=on)
    ;;
  *) printf 'FAIL: SMOKE_BOOT_MEDIA must be optical or usb\n' >&2; exit 1 ;;
esac

install -d -m 0755 "$report_dir"
: > "$log_path"

machine_options=(-machine pc)
firmware_options=()
vga=${SMOKE_VGA:-}
if [[ -z "$vga" ]]; then
  if qemu-system-x86_64 -vga help 2>&1 | grep -qw virtio; then
    vga=virtio
  else
    vga=std
  fi
fi
case ${SMOKE_FIRMWARE:-bios} in
  bios) ;;
  uefi)
    ovmf_code=${OVMF_CODE:-}
    ovmf_vars=${OVMF_VARS_TEMPLATE:-}
    if [[ -z "$ovmf_code" ]]; then
      for candidate in \
        /usr/share/edk2/ovmf/OVMF_CODE.fd \
        /usr/share/OVMF/OVMF_CODE.fd \
        /usr/share/edk2/x64/OVMF_CODE.4m.fd \
        /usr/share/edk2-ovmf/x64/OVMF_CODE.4m.fd \
        /usr/share/OVMF/x64/OVMF_CODE.4m.fd \
        /usr/share/edk2/OVMF_CODE_4M.fd; do
        if [[ -r "$candidate" ]]; then
          ovmf_code=$candidate
          break
        fi
      done
    fi
    if [[ -z "$ovmf_vars" ]]; then
      for candidate in \
        /usr/share/edk2/ovmf/OVMF_VARS.fd \
        /usr/share/OVMF/OVMF_VARS.fd \
        /usr/share/edk2/x64/OVMF_VARS.4m.fd \
        /usr/share/edk2-ovmf/x64/OVMF_VARS.4m.fd \
        /usr/share/OVMF/x64/OVMF_VARS.4m.fd \
        /usr/share/edk2/OVMF_VARS_4M.fd; do
        if [[ -r "$candidate" ]]; then
          ovmf_vars=$candidate
          break
        fi
      done
    fi
    [[ -n "$ovmf_code" && -r "$ovmf_code" && -n "$ovmf_vars" && -r "$ovmf_vars" ]] || {
      printf 'FAIL: UEFI firmware was not found. Install OVMF or set OVMF_CODE.\n' >&2
      exit 1
    }
    cp "$ovmf_vars" "$serial_dir/OVMF_VARS.fd"
    # Optical UEFI needs Q35 AHCI. USB UEFI on this Q35+XHCI combination can
    # stall in firmware, while the legacy PC chipset reaches Plasma.
    if [[ "$boot_media" == usb ]]; then
      machine_options=(-machine pc)
    else
      machine_options=(-machine q35)
    fi
    firmware_options=(-drive "if=pflash,format=raw,readonly=on,file=$ovmf_code"
      -drive "if=pflash,format=raw,file=$serial_dir/OVMF_VARS.fd")
    vga=std
    ;;
  secureboot)
    ovmf_code=${OVMF_CODE:-}
    ovmf_vars=${OVMF_VARS_TEMPLATE:-}
    if [[ -z "$ovmf_code" ]]; then
      for candidate in \
        /usr/share/edk2/ovmf/OVMF_CODE.secboot.fd \
        /usr/share/edk2/x64/OVMF_CODE.secboot.4m.fd \
        /usr/share/edk2-ovmf/x64/OVMF_CODE.secboot.4m.fd \
        /usr/share/OVMF/x64/OVMF_CODE.secboot.4m.fd; do
        if [[ -r "$candidate" ]]; then
          ovmf_code=$candidate
          break
        fi
      done
    fi
    if [[ -z "$ovmf_vars" ]]; then
      for candidate in \
        /usr/share/edk2/ovmf/OVMF_VARS.secboot.fd \
        /usr/share/edk2/x64/OVMF_VARS.secboot.4m.fd \
        /usr/share/edk2/x64/OVMF_VARS.4m.fd \
        /usr/share/edk2/OVMF_VARS_4M.fd; do
        if [[ -r "$candidate" ]]; then
          ovmf_vars=$candidate
          break
        fi
      done
    fi
    [[ -n "$ovmf_code" && -r "$ovmf_code" && -n "$ovmf_vars" && -r "$ovmf_vars" ]] || {
      printf 'FAIL: supply enrolled-key OVMF_CODE and OVMF_VARS_TEMPLATE for Secure Boot\n' >&2
      exit 1
    }
    cp "$ovmf_vars" "$serial_dir/OVMF_VARS.fd"
    machine_options=(-machine q35,smm=on -global driver=cfi.pflash01,property=secure,value=on)
    firmware_options=(-drive "if=pflash,format=raw,readonly=on,file=$ovmf_code"
      -drive "if=pflash,format=raw,file=$serial_dir/OVMF_VARS.fd")
    vga=std
    ;;
  *) printf 'FAIL: SMOKE_FIRMWARE must be bios, uefi or secureboot\n' >&2; exit 1 ;;
esac

acceleration=(-accel tcg,thread=multi -cpu max)
monitor_options=()
if [[ -n ${SMOKE_QMP_SOCKET:-} ]]; then
  monitor_options=(-qmp "unix:$SMOKE_QMP_SOCKET,server=on,wait=off")
fi
if [[ ${SMOKE_ACCEL:-auto} != tcg && -r /dev/kvm && -w /dev/kvm ]]; then
  acceleration=(-enable-kvm -cpu host)
fi

printf 'Starting offline %s VM smoke test (timeout: %ss)...\n' "$boot_media" "$timeout_seconds"
qemu-system-x86_64 \
  "${acceleration[@]}" \
  "${machine_options[@]}" \
  "${firmware_options[@]}" \
  -m "$memory" \
  -smp "$cpus" \
  -vga "$vga" \
  "${media_options[@]}" \
  -nic none \
  -display none \
  -chardev "socket,id=serial0,path=$serial_dir/serial.sock,server=on,wait=off,logfile=$log_path" \
  -serial chardev:serial0 \
  -monitor none \
  "${monitor_options[@]}" \
  -no-reboot \
  >"$report_dir/smoke-qemu.log" 2>&1 &
qemu_pid=$!

# OVMF can stall if a serial client attaches while firmware is still handing
# off the USB or optical boot image. Wait until the live getty is up, then
# probe the desktop. BIOS guests tolerate an immediate serial connection.
if [[ ${SMOKE_FIRMWARE:-bios} != bios ]]; then
  deadline=$((SECONDS + timeout_seconds))
  while (( SECONDS < deadline )); do
    if grep -q 'login:' "$log_path"; then
      break
    fi
    if ! kill -0 "$qemu_pid" 2>/dev/null; then
      printf 'FAIL: UEFI VM exited before the serial login prompt\n' >&2
      tail -n 60 "$log_path" >&2
      exit 1
    fi
    sleep 1
  done
  if ! grep -q 'login:' "$log_path"; then
    printf 'FAIL: UEFI guest did not reach the serial login prompt\n' >&2
    tail -n 60 "$log_path" >&2
    exit 1
  fi
fi

if python3 "$ROOT_DIR/tests/guest-boot-probe.py" "$serial_dir/serial.sock" "$LIVE_USERNAME" "$timeout_seconds" "${SMOKE_FIRMWARE:-bios}"; then
  printf 'Log: %s\n' "$log_path"
else
  tail -n 60 "$log_path" >&2
  exit 1
fi
