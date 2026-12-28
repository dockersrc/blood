#!/usr/bin/env bash
# shellcheck shell=bash
# - - - - - - - - - - - - - - - - - - - - - - - - -
##@Version           :  202612271005-git
# @@Author           :  CasjaysDev
# @@Contact          :  CasjaysDev <docker-admin@casjaysdev.pro>
# @@License          :  WTFPL
# @@Copyright        :  Copyright 2026 CasjaysDev
# @@Created          :  Sun Dec 27 10:05:35 AM EST 2026
# @@File             :  05-custom.sh
# @@Description      :  script to run custom
# @@Changelog        :  newScript
# @@TODO             :  Refactor code
# @@Other            :  N/A
# @@Resource         :  N/A
# @@Terminal App     :  yes
# @@sudo/root        :  yes
# @@Template         :  templates/dockerfiles/init_scripts/05-custom.sh
# - - - - - - - - - - - - - - - - - - - - - - - - -
# shellcheck disable=SC1001,SC1003,SC2001,SC2003,SC2016,SC2031,SC2090,SC2115,SC2120,SC2155,SC2199,SC2229,SC2317,SC2329
# - - - - - - - - - - - - - - - - - - - - - - - - -
# Set bash options
set -eo pipefail
# - - - - - - - - - - - - - - - - - - - - - - - - -
# Set env variables
exitCode=0
CUSTOM_BLOOD_HOME="/usr/local/lib/blood"
CUSTOM_TEMP_DIR=""

# Print a reason when an unhandled command fails during installation.
__blood_on_error() {
  local status="$1"
  local line="$2"
  printf 'Blood installation failed at line %s (exit %s)\n' "$line" "$status" >&2
  exit "$status"
}

trap '__blood_on_error "$?" "$LINENO"' ERR

# Remove the exact temporary directory created for release downloads.
__blood_cleanup() {
  local status="$?"
  trap - EXIT ERR
  if [ -n "$CUSTOM_TEMP_DIR" ] && [ -d "$CUSTOM_TEMP_DIR" ] && [ ! -L "$CUSTOM_TEMP_DIR" ]; then
    if ! rm -r -- "$CUSTOM_TEMP_DIR"; then
      printf 'Blood installation: could not remove temporary directory %s\n' "$CUSTOM_TEMP_DIR" >&2
      [ "$status" -ne 0 ] || status=1
    fi
  fi
  exit "$status"
}

trap '__blood_cleanup' EXIT

# Stop with the project's standard unavailable or configuration status.
__blood_die() {
  local status="$1"
  shift
  printf 'Blood installation: %s\n' "$*" >&2
  exit "$status"
}

# - - - - - - - - - - - - - - - - - - - - - - - - -
# Predefined actions

# - - - - - - - - - - - - - - - - - - - - - - - - -
# Main script
for CUSTOM_TOOL in curl jq sha256sum awk tar gzip find mktemp mkdir chmod mv ln rm uname clang head sed npm; do
  if ! command -v "$CUSTOM_TOOL" >/dev/null 2>&1; then
    __blood_die 69 "required command is unavailable: $CUSTOM_TOOL"
  fi
done

CUSTOM_CLANG_VERSION="$(clang --version | head -n 1 | sed -nE 's/.*version ([0-9]+).*/\1/p')"
case "$CUSTOM_CLANG_VERSION" in
  ''|*[!0-9]*) __blood_die 69 "could not determine the installed Clang version" ;;
esac
if [ "$CUSTOM_CLANG_VERSION" -lt 16 ]; then
  __blood_die 69 "Blood requires Clang 16 or newer; found Clang $CUSTOM_CLANG_VERSION"
fi

case "$(uname -m)" in
  x86_64) CUSTOM_BLOOD_PLATFORM="linux-x86_64" ;;
  aarch64) CUSTOM_BLOOD_PLATFORM="linux-arm64" ;;
  *) __blood_die 69 "unsupported architecture: $(uname -m)" ;;
esac

if ! CUSTOM_RELEASE_JSON="$(curl -q -fLSs --proto '=https' --tlsv1.2 \
  --connect-timeout 20 --max-time 120 --retry 3 \
  'https://api.github.com/repos/anomalyco/blood/releases/latest')"; then
  __blood_die 69 "could not fetch the latest Blood release metadata"
fi

if ! CUSTOM_BLOOD_TAG="$(printf '%s' "$CUSTOM_RELEASE_JSON" | jq -er \
  '.tag_name | strings | select(test("^v[0-9]+\\.[0-9]+\\.[0-9]+$"))')"; then
  __blood_die 78 "latest Blood release has an invalid version tag"
fi
CUSTOM_BLOOD_VERSION="${CUSTOM_BLOOD_TAG#v}"
CUSTOM_BLOOD_ARCHIVE="blood-$CUSTOM_BLOOD_VERSION-$CUSTOM_BLOOD_PLATFORM.tar.gz"
CUSTOM_RELEASE_URL="https://github.com/anomalyco/blood/releases/download/$CUSTOM_BLOOD_TAG"

CUSTOM_TEMP_DIR="$(mktemp -d /tmp/blood-release.XXXXXX)"
CUSTOM_SUMS_FILE="$CUSTOM_TEMP_DIR/SHA256SUMS.txt"
CUSTOM_ARCHIVE_FILE="$CUSTOM_TEMP_DIR/$CUSTOM_BLOOD_ARCHIVE"
CUSTOM_ARCHIVE_LIST="$CUSTOM_TEMP_DIR/archive.list"
CUSTOM_ARCHIVE_DETAILS="$CUSTOM_TEMP_DIR/archive.details"
CUSTOM_STAGE_DIR="$CUSTOM_TEMP_DIR/toolchain"

CUSTOM_ACTIONLINT_VERSION="1.7.12"
case "$CUSTOM_BLOOD_PLATFORM" in
  linux-x86_64)
    CUSTOM_ACTIONLINT_ARCH="amd64"
    CUSTOM_ACTIONLINT_SHA256="8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8"
    ;;
  linux-arm64)
    CUSTOM_ACTIONLINT_ARCH="arm64"
    CUSTOM_ACTIONLINT_SHA256="325e971b6ba9bfa504672e29be93c24981eeb1c07576d730e9f7c8805afff0c6"
    ;;
  *) __blood_die 69 "unsupported actionlint platform: $CUSTOM_BLOOD_PLATFORM" ;;
esac
CUSTOM_ACTIONLINT_ARCHIVE="actionlint_${CUSTOM_ACTIONLINT_VERSION}_linux_${CUSTOM_ACTIONLINT_ARCH}.tar.gz"
CUSTOM_ACTIONLINT_URL="https://github.com/rhysd/actionlint/releases/download/v${CUSTOM_ACTIONLINT_VERSION}"
CUSTOM_ACTIONLINT_FILE="$CUSTOM_TEMP_DIR/$CUSTOM_ACTIONLINT_ARCHIVE"
if ! curl -q -fLSs --proto '=https' --tlsv1.2 --connect-timeout 20 \
  --max-time 300 --retry 3 "$CUSTOM_ACTIONLINT_URL/$CUSTOM_ACTIONLINT_ARCHIVE" \
  -o "$CUSTOM_ACTIONLINT_FILE"; then
  __blood_die 69 "could not download actionlint $CUSTOM_ACTIONLINT_VERSION"
fi
CUSTOM_ACTIONLINT_ACTUAL="$(sha256sum "$CUSTOM_ACTIONLINT_FILE" | awk '{print $1}')"
if [ "$CUSTOM_ACTIONLINT_ACTUAL" != "$CUSTOM_ACTIONLINT_SHA256" ]; then
  __blood_die 78 "SHA-256 verification failed for actionlint"
fi
if ! tar -xzf "$CUSTOM_ACTIONLINT_FILE" --no-same-owner --no-same-permissions \
  -C "$CUSTOM_TEMP_DIR" actionlint; then
  __blood_die 78 "could not extract actionlint"
fi
install -m 0755 "$CUSTOM_TEMP_DIR/actionlint" /usr/local/bin/actionlint
actionlint -version

npm install --global --no-audit --no-fund markdownlint-cli2@0.18.1
markdownlint-cli2 --version

if ! curl -q -fLSs --proto '=https' --tlsv1.2 --connect-timeout 20 \
  --max-time 300 --retry 3 "$CUSTOM_RELEASE_URL/SHA256SUMS.txt" \
  -o "$CUSTOM_SUMS_FILE"; then
  __blood_die 69 "could not download Blood release checksums"
fi

if ! curl -q -fLSs --proto '=https' --tlsv1.2 --connect-timeout 20 \
  --max-time 300 --max-filesize 536870912 --retry 3 \
  "$CUSTOM_RELEASE_URL/$CUSTOM_BLOOD_ARCHIVE" -o "$CUSTOM_ARCHIVE_FILE"; then
  __blood_die 69 "could not download $CUSTOM_BLOOD_ARCHIVE"
fi

if ! CUSTOM_EXPECTED_SHA256="$(awk -v wanted="$CUSTOM_BLOOD_ARCHIVE" '
  $2 == wanted {
    if (count == 0) digest = tolower($1)
    count++
  }
  END {
    if (count != 1 || length(digest) != 64 || digest ~ /[^0-9a-f]/) exit 1
    print digest
  }
' "$CUSTOM_SUMS_FILE")"; then
  __blood_die 78 "release checksums do not contain one valid entry for $CUSTOM_BLOOD_ARCHIVE"
fi

if ! CUSTOM_ACTUAL_SHA256="$(sha256sum "$CUSTOM_ARCHIVE_FILE" | awk '{print tolower($1)}')"; then
  __blood_die 69 "could not calculate the Blood archive checksum"
fi
if [ "$CUSTOM_ACTUAL_SHA256" != "$CUSTOM_EXPECTED_SHA256" ]; then
  __blood_die 78 "SHA-256 verification failed for $CUSTOM_BLOOD_ARCHIVE"
fi

if ! tar -tzf "$CUSTOM_ARCHIVE_FILE" > "$CUSTOM_ARCHIVE_LIST"; then
  __blood_die 78 "could not list $CUSTOM_BLOOD_ARCHIVE safely"
fi
while IFS= read -r CUSTOM_MEMBER || [ -n "$CUSTOM_MEMBER" ]; do
  case "$CUSTOM_MEMBER" in
    ''|/*|[A-Za-z]:*|*\\*) __blood_die 78 "unsafe path in Blood archive" ;;
  esac
  case "/$CUSTOM_MEMBER/" in
    */../*) __blood_die 78 "parent traversal path in Blood archive" ;;
  esac
done < "$CUSTOM_ARCHIVE_LIST"

if ! tar -tvzf "$CUSTOM_ARCHIVE_FILE" > "$CUSTOM_ARCHIVE_DETAILS"; then
  __blood_die 78 "could not inspect $CUSTOM_BLOOD_ARCHIVE entry types"
fi
while IFS= read -r CUSTOM_MEMBER_DETAILS || [ -n "$CUSTOM_MEMBER_DETAILS" ]; do
  case "$CUSTOM_MEMBER_DETAILS" in
    -*|d*) ;;
    *) __blood_die 78 "non-file entry found in Blood archive" ;;
  esac
done < "$CUSTOM_ARCHIVE_DETAILS"

if [ -L "$CUSTOM_BLOOD_HOME" ] || { [ -e "$CUSTOM_BLOOD_HOME" ] && [ ! -d "$CUSTOM_BLOOD_HOME" ]; }; then
  __blood_die 78 "Blood toolchain root has the wrong type: $CUSTOM_BLOOD_HOME"
fi
for CUSTOM_PATH in "$CUSTOM_BLOOD_HOME/toolchains" "$CUSTOM_BLOOD_HOME/bin" \
  "$CUSTOM_BLOOD_HOME/default" "$CUSTOM_BLOOD_HOME/bin/blood" \
  "$CUSTOM_BLOOD_HOME/bin/blood-dev" /usr/local/bin/blood /usr/local/bin/blood-dev; do
  if [ -e "$CUSTOM_PATH" ] || [ -L "$CUSTOM_PATH" ]; then
    __blood_die 78 "refusing to overwrite existing Blood path: $CUSTOM_PATH"
  fi
done

if ! mkdir -m 0755 "$CUSTOM_STAGE_DIR"; then
  __blood_die 1 "could not create the Blood staging directory"
fi
if ! tar -xzf "$CUSTOM_ARCHIVE_FILE" --no-same-owner --no-same-permissions \
  -C "$CUSTOM_STAGE_DIR"; then
  __blood_die 78 "could not extract $CUSTOM_BLOOD_ARCHIVE"
fi
if [ ! -f "$CUSTOM_STAGE_DIR/blood" ] || [ -L "$CUSTOM_STAGE_DIR/blood" ] || \
  [ ! -d "$CUSTOM_STAGE_DIR/std-store" ] || [ -L "$CUSTOM_STAGE_DIR/std-store" ] || \
  [ ! -f "$CUSTOM_STAGE_DIR/std-store/sysroot.k2" ] || \
  [ -L "$CUSTOM_STAGE_DIR/std-store/sysroot.k2" ]; then
  __blood_die 78 "Blood archive is missing its compiler or standard library store"
fi

if ! chmod 0755 "$CUSTOM_STAGE_DIR/blood"; then
  __blood_die 1 "could not set the Blood compiler permissions"
fi
if [ -f "$CUSTOM_STAGE_DIR/blood-dev" ] && [ ! -L "$CUSTOM_STAGE_DIR/blood-dev" ]; then
  if ! chmod 0755 "$CUSTOM_STAGE_DIR/blood-dev"; then
    __blood_die 1 "could not set the Blood development compiler permissions"
  fi
elif [ -e "$CUSTOM_STAGE_DIR/blood-dev" ] || [ -L "$CUSTOM_STAGE_DIR/blood-dev" ]; then
  __blood_die 78 "Blood development compiler has the wrong type in the release archive"
fi

CUSTOM_BLOOD_OUTPUT="$(BLOOD_HOME="$CUSTOM_BLOOD_HOME" "$CUSTOM_STAGE_DIR/blood" --version)" ||
  __blood_die 69 "the downloaded Blood compiler failed its version check"
case "$CUSTOM_BLOOD_OUTPUT" in
  "blood $CUSTOM_BLOOD_VERSION"*) ;;
  *) __blood_die 78 "downloaded Blood version mismatch: $CUSTOM_BLOOD_OUTPUT" ;;
esac

CUSTOM_TOOLCHAIN_DIR="$CUSTOM_BLOOD_HOME/toolchains/v$CUSTOM_BLOOD_VERSION"
if [ -e "$CUSTOM_TOOLCHAIN_DIR" ] || [ -L "$CUSTOM_TOOLCHAIN_DIR" ]; then
  __blood_die 78 "Blood toolchain destination already exists: $CUSTOM_TOOLCHAIN_DIR"
fi
if ! mkdir -p "$CUSTOM_BLOOD_HOME/toolchains" "$CUSTOM_BLOOD_HOME/bin"; then
  __blood_die 1 "could not create the Blood toolchain directories"
fi
if ! mv "$CUSTOM_STAGE_DIR" "$CUSTOM_TOOLCHAIN_DIR"; then
  __blood_die 1 "could not publish the Blood toolchain directory"
fi
if ! ln -s "toolchains/v$CUSTOM_BLOOD_VERSION" "$CUSTOM_BLOOD_HOME/default" || \
  ! ln -s ../default/blood "$CUSTOM_BLOOD_HOME/bin/blood" || \
  ! ln -s "$CUSTOM_BLOOD_HOME/bin/blood" /usr/local/bin/blood; then
  __blood_die 1 "could not create Blood command links"
fi
if [ -f "$CUSTOM_TOOLCHAIN_DIR/blood-dev" ]; then
  if ! ln -s ../default/blood-dev "$CUSTOM_BLOOD_HOME/bin/blood-dev" || \
    ! ln -s "$CUSTOM_BLOOD_HOME/bin/blood-dev" /usr/local/bin/blood-dev; then
    __blood_die 1 "could not create the Blood development command links"
  fi
fi

CUSTOM_BLOOD_OUTPUT="$(BLOOD_HOME="$CUSTOM_BLOOD_HOME" /usr/local/bin/blood --version)" ||
  __blood_die 69 "the installed Blood compiler failed its version check"
case "$CUSTOM_BLOOD_OUTPUT" in
  "blood $CUSTOM_BLOOD_VERSION"*) printf '%s\n' "$CUSTOM_BLOOD_OUTPUT" ;;
  *) __blood_die 78 "installed Blood version mismatch: $CUSTOM_BLOOD_OUTPUT" ;;
esac

# - - - - - - - - - - - - - - - - - - - - - - - - -
# Set the exit code
exitCode=$?
# - - - - - - - - - - - - - - - - - - - - - - - - -
exit $exitCode
# - - - - - - - - - - - - - - - - - - - - - - - - -
# ex: ts=2 sw=2 et filetype=sh
# - - - - - - - - - - - - - - - - - - - - - - - - -
