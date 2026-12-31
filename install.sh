#!/bin/sh
# Installs playserv-world, the command-line tool of PlayServ, on macOS and Linux:
#
#   curl -fsSL https://github.com/playserv1/playserv-world/releases/latest/download/install.sh | sh
#
# PLAYSERV_WORLD_VERSION  a version to install instead of the newest, for example 0.1.0
# PLAYSERV_WORLD_DIR      the folder to install into (default: ~/.local/bin, or /usr/local/bin for root)
set -eu

fail() { echo "playserv-world was not installed: $1" >&2; exit 1; }

main() {
  releases="https://github.com/playserv1/playserv-world/releases"
  version="${PLAYSERV_WORLD_VERSION:-}"
  if [ -n "${PLAYSERV_WORLD_DOWNLOAD:-}" ]; then from="$PLAYSERV_WORLD_DOWNLOAD"
  elif [ -n "$version" ]; then from="$releases/download/v${version#v}"
  else from="$releases/latest/download"
  fi

  os="$(uname -s)"
  cpu="$(uname -m)"
  case "$os $cpu" in
    "Darwin arm64")  system=macos-arm64 ;;
    "Darwin x86_64") system=macos-x64 ;;
    "Linux x86_64")  system=linux-x64 ;;
    MINGW*|MSYS*|CYGWIN*) fail "on Windows run this in PowerShell: irm $releases/latest/download/install.ps1 | iex" ;;
    *) fail "it runs on macOS (arm64, x64), Linux x64 and Windows x64, and this is $os $cpu." ;;
  esac
  file="playserv-world-$system"

  if [ -n "${PLAYSERV_WORLD_DIR:-}" ]; then folder="$PLAYSERV_WORLD_DIR"
  elif [ "$(id -u)" = 0 ]; then folder=/usr/local/bin
  else folder="$HOME/.local/bin"
  fi
  mkdir -p "$folder" || fail "the folder $folder cannot be created."

  # In the same folder, so that the last step only renames the file
  temporary="$(mktemp -d "$folder/.playserv-world.XXXXXX")" || fail "the folder $folder cannot be written to."
  trap 'rm -rf "$temporary"' EXIT
  trap 'exit 130' INT TERM

  echo "Downloading $file"
  curl -fsSL --retry 3 "$from/SHA256SUMS" -o "$temporary/SHA256SUMS" || fail "$from/SHA256SUMS could not be downloaded."
  curl -fsSL --retry 3 "$from/$file" -o "$temporary/playserv-world" || fail "$from/$file could not be downloaded."

  expected="$(awk -v file="$file" '$2 == file { print $1 }' "$temporary/SHA256SUMS")"
  if command -v sha256sum >/dev/null 2>&1; then actual="$(sha256sum < "$temporary/playserv-world")"
  else actual="$(shasum -a 256 < "$temporary/playserv-world")"
  fi
  [ -n "$expected" ] && [ "${actual%% *}" = "$expected" ] || fail "the downloaded file is damaged. Run the command again."

  chmod 755 "$temporary/playserv-world"
  installed="$("$temporary/playserv-world" version 2>/dev/null)" \
    || fail "the program does not start here. On Linux it needs glibc, as in Ubuntu, Debian and Fedora."
  mv -f "$temporary/playserv-world" "$folder/playserv-world"
  echo "Installed $installed in $folder"

  if [ -n "${GITHUB_PATH:-}" ]; then
    echo "$folder" >> "$GITHUB_PATH"
    return
  fi
  case ":$PATH:" in *":$folder:"*) return ;; esac

  line="export PATH=\"$folder:\$PATH\""
  case "${SHELL:-}" in
    */zsh)  profile="$HOME/.zshrc" ;;
    */bash) if [ "$os" = Darwin ]; then profile="$HOME/.bash_profile"; else profile="$HOME/.bashrc"; fi ;;
    *)      profile="$HOME/.profile" ;;
  esac
  if ! grep -qsF "$line" "$profile"; then
    printf '\n# playserv-world\n%s\n' "$line" >> "$profile" || echo "Add this line to the profile of your shell: $line"
  fi
  echo "New terminals will find it. For this one, run:"
  echo "  $line"
}

main
