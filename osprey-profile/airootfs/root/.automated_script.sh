#!/usr/bin/env bash
# Optional automated live-session script hook (matches standard archiso convention)
script_cmdline() {
  local param
  for param in $(</proc/cmdline); do
    case "${param}" in
      script=*)
        echo "${param#*=}"
        return 0
        ;;
    esac
  done
}

automated_script() {
  local script rt
  script="$(script_cmdline)"
  if [[ -n "${script}" && ! -f /tmp/startup_script ]]; then
    if [[ "${script}" =~ ^((http|https|ftp|tftp)://) ]]; then
      printf 'Osprey OS: downloading %s\n' "${script}"
      curl -fsSL --retry-connrefused --retry 10 -o /tmp/startup_script "${script}"
      rt=$?
    else
      cp "${script}" /tmp/startup_script
      rt=$?
    fi
    if [[ ${rt} -eq 0 ]]; then
      chmod +x /tmp/startup_script
      /tmp/startup_script
    fi
  fi
}

if [[ $(tty) == "/dev/tty1" ]]; then
  automated_script
fi
