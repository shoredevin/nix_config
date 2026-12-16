TARGET_USER=""
HOST_NAME=""

usage() {
  cat <<EOF
Usage: $(basename "$0") -h <hostname> -u <user>

Updates a remote machine using the current flake on the local machine.

Options:
  -h  Host name (e.g., thunkpad, office, livingroom) [Required]
  -u  SSH user on target host (default: ${TARGET_USER})
  -?  Show this help message
EOF
  exit 1
}

while getopts "h:u:?" opt; do
  case "$opt" in
    h) HOST_NAME="$OPTARG" ;;
    u) TARGET_USER="$OPTARG" ;;
    \?) usage ;;
  esac
done

# Validate required arguments
if [[ -z "${HOST_NAME}" || -z "${TARGET_USER}" ]]; then
  echo "Error: Host name (-h) and User (-u) are required. Pass -? or usage info" >&2
  exit 1
fi

echo "remote rebuild"
nixos-rebuild switch --flake .#${HOST_NAME} --target-host ${TARGET_USER}@${HOST_NAME} --build-host ${TARGET_USER}@${HOST_NAME}
