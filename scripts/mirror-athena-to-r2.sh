#!/usr/bin/env bash
# Mirror packages from Athena OS's pacman repo into your Cloudflare R2 [osprey] repo.
#
# Preserves all original package licenses and embedded copyright notices.
# By default, skips `linux-aegis-*`, `dory-*`, and `athena-uki-*` so your
# Osprey 7.4.0 kernel, Limine-patched `osprey-dory`, and `rebuild-ukis` are
# never overwritten. Set SKIP_REGEX="" to mirror literally every package.
#
# Required env vars:
#   R2_ENDPOINT            e.g. https://81c2a054773b9b6bafd83c228d53b1c8.r2.cloudflarestorage.com
#   R2_BUCKET              e.g. osprey
#   AWS_ACCESS_KEY_ID      R2 API token access key ID
#   AWS_SECRET_ACCESS_KEY  R2 API token secret access key
#
# Optional env vars:
#   ATHENA_BASE_URL        default: https://hub.athenaos.org/athena/os/x86_64
#   REPO_NAME              default: osprey
#   REPO_ARCH              default: x86_64
#   SKIP_REGEX             default: ^(linux-aegis|dory-|athena-uki-)
#   GPG_KEY_ID             if set, signs all mirrored packages and osprey.db
#   GPG_PASSPHRASE         optional passphrase for GPG_KEY_ID
#   WORK_DIR               default: /tmp/mirror-athena-to-r2
#   R2_PUBLIC_URL          default: https://pub-bf67e66a8c2b4b448f0aaf2788965dd3.r2.dev
set -euo pipefail

ATHENA_BASE_URL="${ATHENA_BASE_URL:-https://hub.athenaos.org/athena/os/x86_64}"
REPO_NAME="${REPO_NAME:-osprey}"
REPO_ARCH="${REPO_ARCH:-x86_64}"
SKIP_REGEX="${SKIP_REGEX-^(linux-aegis|dory-|athena-uki-)}"
WORK_DIR="${WORK_DIR:-/tmp/mirror-athena-to-r2}"
R2_PUBLIC_URL="${R2_PUBLIC_URL:-https://pub-bf67e66a8c2b4b448f0aaf2788965dd3.r2.dev}"

for var in R2_ENDPOINT R2_BUCKET AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY; do
  if [[ -z "${!var:-}" ]]; then
    echo "ERROR: Required environment variable '$var' is not set." >&2
    exit 1
  fi
done

REMOTE_PREFIX="s3://${R2_BUCKET}/${REPO_NAME}/os/${REPO_ARCH}"
STAGE="${WORK_DIR}/stage"
mkdir -p "${STAGE}"

MIRRORS=(
  "${ATHENA_BASE_URL}"
  "https://ftp.halifax.rwth-aachen.de/athena/os/${REPO_ARCH}"
  "https://sync.athenaos.org/athena/os/${REPO_ARCH}"
)

db_fetched=false
for base in "${MIRRORS[@]}"; do
  echo ">> Downloading Athena repo DB from ${base}/athena.db ..."
  if curl -fsSL --retry 2 -o "${WORK_DIR}/athena.db" "${base}/athena.db"; then
    db_fetched=true
    break
  fi
done
if [[ "${db_fetched}" != true ]]; then
  echo "ERROR: Could not download athena.db from any mirror." >&2
  exit 1
fi

echo ">> Parsing package filenames from athena.db ..."
mapfile -t ALL_FILES < <(
  python3 - "${WORK_DIR}/athena.db" <<'PY'
import sys, tarfile
with tarfile.open(sys.argv[1], "r:*") as tf:
    for m in tf.getmembers():
        if m.name.endswith("/desc"):
            data = tf.extractfile(m).read().decode("utf-8", errors="replace").splitlines()
            for i, line in enumerate(data):
                if line.strip() == "%FILENAME%" and i + 1 < len(data):
                    print(data[i + 1].strip())
                    break
PY
)

echo ">> Found ${#ALL_FILES[@]} package(s) in athena.db"

TO_UPLOAD=()
MISSING=()
SKIPPED=0
for fname in "${ALL_FILES[@]}"; do
  if [[ -n "${SKIP_REGEX}" && "${fname}" =~ ${SKIP_REGEX} ]]; then
    echo "   SKIP: ${fname}"
    ((SKIPPED+=1))
    continue
  fi
  encoded="$(python3 -c 'import sys, urllib.parse; print(urllib.parse.quote(sys.argv[1]))' "${fname}")"
  fetched=false
  for base in "${MIRRORS[@]}"; do
    if curl -fsSL --retry 2 -o "${STAGE}/${fname}" "${base}/${encoded}"; then
      if [[ "${fname}" == *.zst ]] && ! zstd -tq "${STAGE}/${fname}"; then
        echo "   WARN: invalid zstd from ${base} for ${fname}, trying next mirror"
        rm -f "${STAGE}/${fname}"
        continue
      fi
      echo "   GET : ${fname} (from ${base})"
      TO_UPLOAD+=("${STAGE}/${fname}")
      fetched=true
      break
    fi
  done
  if [[ "${fetched}" != true ]]; then
    echo "   WARN: 404/unavailable on all mirrors, skipping ${fname}"
    rm -f "${STAGE}/${fname}"
    MISSING+=("${fname}")
  fi
done

echo ">> Downloaded ${#TO_UPLOAD[@]} package(s), skipped ${SKIPPED}, missing ${#MISSING[@]}."
if [[ ${#MISSING[@]} -gt 0 ]]; then
  printf '>> Missing packages (skipped):\n'
  printf '   - %s\n' "${MISSING[@]}"
fi
if [[ ${#TO_UPLOAD[@]} -eq 0 ]]; then
  echo "ERROR: No packages downloaded." >&2
  exit 1
fi

# Pull existing osprey DB from R2 if present so we merge instead of overwriting
echo ">> Pulling existing ${REPO_NAME}.db (if present) from ${REMOTE_PREFIX} ..."
aws s3 cp "${REMOTE_PREFIX}/${REPO_NAME}.db.tar.gz" "${STAGE}/${REPO_NAME}.db.tar.gz" \
  --endpoint-url "${R2_ENDPOINT}" || true
aws s3 cp "${REMOTE_PREFIX}/${REPO_NAME}.files.tar.gz" "${STAGE}/${REPO_NAME}.files.tar.gz" \
  --endpoint-url "${R2_ENDPOINT}" || true

[[ -f "${STAGE}/${REPO_NAME}.db.tar.gz" ]] && ln -sf "${REPO_NAME}.db.tar.gz" "${STAGE}/${REPO_NAME}.db"
[[ -f "${STAGE}/${REPO_NAME}.files.tar.gz" ]] && ln -sf "${REPO_NAME}.files.tar.gz" "${STAGE}/${REPO_NAME}.files"

# Optional GPG signing (recommended for public repos)
REPO_ADD_ARGS=()
if [[ -n "${GPG_KEY_ID:-}" ]]; then
  PASS_FILE="$(mktemp)"
  chmod 600 "${PASS_FILE}"
  trap 'rm -f "${PASS_FILE}"' EXIT
  printf '%s' "${GPG_PASSPHRASE:-}" > "${PASS_FILE}"
  echo ">> Signing ${#TO_UPLOAD[@]} package(s) with GPG key ${GPG_KEY_ID} ..."
  for f in "${TO_UPLOAD[@]}"; do
    gpg --batch --yes --passphrase-file "${PASS_FILE}" --pinentry-mode loopback \
      -u "${GPG_KEY_ID}" --detach-sign --no-armor "${f}"
  done
  REPO_ADD_ARGS+=(--sign --key "${GPG_KEY_ID}")
fi

echo ">> Updating ${REPO_NAME}.db.tar.gz ..."
repo-add "${STAGE}/${REPO_NAME}.db.tar.gz" "${TO_UPLOAD[@]}"

if [[ -n "${GPG_KEY_ID:-}" ]]; then
  for db in "${STAGE}/${REPO_NAME}.db.tar.gz" "${STAGE}/${REPO_NAME}.files.tar.gz"; do
    rm -f "${db}.sig"
    gpg --batch --yes --passphrase-file "${PASS_FILE}" --pinentry-mode loopback \
      -u "${GPG_KEY_ID}" --detach-sign --no-armor "${db}"
    [[ -s "${db}.sig" ]] || { echo "ERROR: Empty signature for ${db}" >&2; exit 1; }
    gpg --verify "${db}.sig" "${db}"
  done
fi

echo ">> Uploading packages and signatures to ${REMOTE_PREFIX} ..."
for f in "${TO_UPLOAD[@]}"; do
  aws s3 cp "${f}" "${REMOTE_PREFIX}/$(basename "${f}")" --endpoint-url "${R2_ENDPOINT}"
  if [[ -f "${f}.sig" ]]; then
    aws s3 cp "${f}.sig" "${REMOTE_PREFIX}/$(basename "${f}").sig" --endpoint-url "${R2_ENDPOINT}"
  fi
done

echo ">> Uploading repo DB files to ${REMOTE_PREFIX} ..."
for ext in db.tar.gz db.tar.gz.sig files.tar.gz files.tar.gz.sig; do
  [[ -f "${STAGE}/${REPO_NAME}.${ext}" ]] || continue
  aws s3 cp "${STAGE}/${REPO_NAME}.${ext}" "${REMOTE_PREFIX}/${REPO_NAME}.${ext}" \
    --endpoint-url "${R2_ENDPOINT}"
done
aws s3 cp "${STAGE}/${REPO_NAME}.db.tar.gz" "${REMOTE_PREFIX}/${REPO_NAME}.db" \
  --endpoint-url "${R2_ENDPOINT}"
aws s3 cp "${STAGE}/${REPO_NAME}.files.tar.gz" "${REMOTE_PREFIX}/${REPO_NAME}.files" \
  --endpoint-url "${R2_ENDPOINT}"
if [[ -f "${STAGE}/${REPO_NAME}.db.tar.gz.sig" ]]; then
  aws s3 cp "${STAGE}/${REPO_NAME}.db.tar.gz.sig" "${REMOTE_PREFIX}/${REPO_NAME}.db.sig" \
    --endpoint-url "${R2_ENDPOINT}"
fi
if [[ -f "${STAGE}/${REPO_NAME}.files.tar.gz.sig" ]]; then
  aws s3 cp "${STAGE}/${REPO_NAME}.files.tar.gz.sig" "${REMOTE_PREFIX}/${REPO_NAME}.files.sig" \
    --endpoint-url "${R2_ENDPOINT}"
fi

echo ">> Done! Verify with:"
echo "   curl -I ${R2_PUBLIC_URL%/}/${REPO_NAME}/os/${REPO_ARCH}/${REPO_NAME}.db"
