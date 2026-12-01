#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODULE_YAML="$REPO_ROOT/module.yaml"
BUILT_JAR="$REPO_ROOT/build/tasks/_astrid_executableJarJvm/astrid-jvm-executable.jar"
MANIFEST="$REPO_ROOT/native-access.mf"

if [[ $# -ge 1 ]]; then
  case "$1" in
    /*) OUTPUT="$1" ;;
    *) OUTPUT="$PWD/$1" ;;
  esac
else
  OUTPUT="$REPO_ROOT/astrid.jar"
fi

read_publishing_version() {
  awk '
    /^[[:space:]]*(#|$)/ { next }
    {
      line = $0
      sub(/[[:space:]]+#.*$/, "", line)
      sub(/[[:space:]]+$/, "", line)
      match(line, /^[ ]*/)
      indent = RLENGTH
      trimmed = substr(line, indent + 1)

      if (indent == 0) {
        in_settings = (trimmed == "settings:")
        settings_child_indent = -1
        in_publishing = 0
        pub_child_indent = -1
        next
      }

      if (!in_settings) next

      if (settings_child_indent < 0) {
        settings_child_indent = indent
      }

      if (indent == settings_child_indent) {
        in_publishing = (trimmed == "publishing:")
        pub_child_indent = -1
        next
      }

      if (in_publishing && indent > settings_child_indent) {
        if (pub_child_indent < 0) {
          pub_child_indent = indent
        }
        if (indent == pub_child_indent && trimmed ~ /^version:[[:space:]]*/) {
          val = trimmed
          sub(/^version:[[:space:]]*/, "", val)
          if ((val ~ /^".*"$/) || (val ~ /^\047.*\047$/)) {
            val = substr(val, 2, length(val) - 2)
          }
          print val
          exit
        }
      }
    }
  ' "$MODULE_YAML"
}

find_jar() {
  if [[ -n "${JAVA_HOME:-}" && -x "$JAVA_HOME/bin/jar" ]]; then
    printf '%s\n' "$JAVA_HOME/bin/jar"
    return 0
  fi
  if command -v jar >/dev/null 2>&1 && jar --version >/dev/null 2>&1; then
    command -v jar
    return 0
  fi
  local cache_dirs=(
    "${KOTLIN_CLI_BOOTSTRAP_CACHE_DIR:-}"
    "$HOME/Library/Caches/JetBrains/Kotlin/extract.cache"
    "${XDG_CACHE_HOME:-$HOME/.cache}/JetBrains/Kotlin/extract.cache"
  )
  local dir candidate
  for dir in "${cache_dirs[@]}"; do
    [[ -n "$dir" && -d "$dir" ]] || continue
    candidate="$(find "$dir" -maxdepth 7 -type f -path '*/bin/jar' 2>/dev/null | sort -r | head -n 1 || true)"
    if [[ -n "$candidate" && -x "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

if [[ ! -f "$MANIFEST" ]]; then
  echo "Error: manifest patch file not found: $MANIFEST" >&2
  exit 1
fi

VERSION="$(read_publishing_version)"
if [[ -z "$VERSION" ]]; then
  echo "Error: settings.publishing.version is not set in $MODULE_YAML" >&2
  exit 1
fi

(
  cd "$REPO_ROOT"
  ./kotlin package -f executable-jar
)

if [[ ! -f "$BUILT_JAR" ]]; then
  echo "Error: expected packaged JAR not found: $BUILT_JAR" >&2
  exit 1
fi

JAR_BIN="$(find_jar)" || {
  echo "Error: could not find a working 'jar' executable (set JAVA_HOME or install a JDK)." >&2
  exit 1
}

mkdir -p "$(dirname "$OUTPUT")"
TMP_DIR="$(mktemp -d "$(dirname "$OUTPUT")/.astrid-dist.XXXXXX")"
TMP_JAR="$TMP_DIR/astrid.jar"
TMP_MANIFEST="$TMP_DIR/manifest.mf"
trap 'rm -rf "$TMP_DIR"' EXIT

awk 'NF { print }' "$MANIFEST" > "$TMP_MANIFEST"
printf 'Implementation-Version: %s\n' "$VERSION" >> "$TMP_MANIFEST"

cp "$BUILT_JAR" "$TMP_JAR"
"$JAR_BIN" ufm "$TMP_JAR" "$TMP_MANIFEST"
mv "$TMP_JAR" "$OUTPUT"
rm -rf "$TMP_DIR"
trap - EXIT

echo "Built $OUTPUT (version $VERSION)"
