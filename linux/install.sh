#!/usr/bin/env bash
# Inkling 2 Mini UD-IQ1_M (RTX A4000) install: downloads llama.cpp b12810 and the GGUF model, then verifies them with SHA256.
# Inkling 2 Mini UD-IQ1_M (RTX A4000) 설치: llama.cpp b12810 과 GGUF 모델을 내려받고 SHA256 으로 검증합니다.
# https://local-bench.xyz
# MIT License
# Usage: ./install.sh   Environment variables: DIR (install folder), DRY_RUN=1
# 사용법: ./install.sh   환경변수: DIR(설치 폴더), DRY_RUN=1
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR="${DIR:-$(dirname "$SCRIPT_DIR")}"
DRY_RUN="${DRY_RUN:-0}"

TAG="b12810"
HF_REV="8078d149286eec7193795413b9e0643da6d11fa1"
LLAMA_BASE="https://github.com/ggml-org/llama.cpp/releases/download/$TAG"
HF_BASE="https://huggingface.co/unsloth/Inkling-2-Mini-GGUF/resolve/$HF_REV"
LLAMA_DIR="$DIR/llama.cpp/$TAG"
MODEL_DIR="$DIR/models"
DL_DIR="$DIR/downloads"

# 항목: 종류|파일이름|주소|크기|sha256|저장 폴더
ITEMS=(
  "llama|llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz|$LLAMA_BASE/llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz|227286099|896094e79fac3bbb820cda906f0fbd0819ee3abb98fcf707b90d66e043efdc55|$DL_DIR"
  "llama|cudart-llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz|$LLAMA_BASE/cudart-llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz|594379618|ec312336301f6ecd3e15e9aee8e1c81003c573705aad83a3a067a2cd077f0818|$DL_DIR"
)
ITEMS+=("model|Inkling-2-Mini-UD-IQ1_M.gguf|$HF_BASE/Inkling-2-Mini-UD-IQ1_M.gguf|8024442304|af7b45e1c0097fb2602d4c69abf72a009cad78e54201da2265853f5ef11a514a|$MODEL_DIR")

file_size() { stat -c%s "$1" 2>/dev/null || stat -f%z "$1"; }

echo "=== Inkling 2 Mini UD-IQ1_M (A4000) install / 설치 ==="
[ "$DRY_RUN" = "1" ] && echo "[DryRun] Nothing is downloaded; plan only. / 아무것도 내려받지 않고, 계획만 출력합니다."
echo "Install folder / 설치 폴더: $DIR"

# GPU 정보
if command -v nvidia-smi >/dev/null 2>&1; then
  GPU_INFO="$(nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader 2>/dev/null || true)"
  if [ -n "$GPU_INFO" ]; then
    echo "GPU: $GPU_INFO"
    case "$GPU_INFO" in
      *A4000*) ;;
      *) echo "Note: this is not an RTX A4000. Results are based on an A4000 (16 GB), so speed and memory headroom may differ."
         echo "참고: RTX A4000 이 아닙니다. 측정 결과는 A4000(16 GB) 기준이라 속도와 메모리 여유가 다를 수 있습니다." ;;
    esac
  else
    echo "Warning: nvidia-smi failed to run. Check your GPU driver." >&2
    echo "경고: nvidia-smi 실행에 실패했습니다. GPU 드라이버를 확인하세요." >&2
  fi
else
  echo "Warning: nvidia-smi was not found. Check that the NVIDIA driver is installed." >&2
  echo "경고: nvidia-smi 를 찾지 못했습니다. NVIDIA 드라이버가 설치되어 있는지 확인하세요." >&2
fi

# 디스크 공간
NEED=1073741824
for it in "${ITEMS[@]}"; do
  IFS='|' read -r kind name url size sha folder <<<"$it"
  if [ ! -f "$folder/$name" ] || [ "$(file_size "$folder/$name")" != "$size" ]; then
    NEED=$((NEED + size))
  fi
done
CHECK_DIR="$DIR"
while [ ! -d "$CHECK_DIR" ] && [ "$CHECK_DIR" != "/" ]; do CHECK_DIR="$(dirname "$CHECK_DIR")"; done
FREE_KB="$(df -Pk "$CHECK_DIR" 2>/dev/null | awk 'NR==2{print $4}' || true)"
if [ -n "${FREE_KB:-}" ]; then
  FREE=$((FREE_KB * 1024))
  echo "Free disk space: $((FREE / 1073741824)) GB (needed: about $((NEED / 1073741824 + 1)) GB) / 디스크 여유 공간: $((FREE / 1073741824)) GB (필요: 약 $((NEED / 1073741824 + 1)) GB)"
  if [ "$FREE" -lt "$NEED" ]; then
    echo "Warning: free disk space may be insufficient. Use the DIR environment variable to choose another location." >&2
    echo "경고: 디스크 여유 공간이 부족할 수 있습니다. DIR 환경변수로 다른 위치를 지정하세요." >&2
  fi
fi

if [ "$DRY_RUN" = "1" ]; then
  for it in "${ITEMS[@]}"; do
    IFS='|' read -r kind name url size sha folder <<<"$it"
    echo
    echo "[DryRun] File to download / 받을 파일: $name ($size bytes / 바이트)"
    echo "  URL / 주소: $url"
    echo "  Saved to / 저장: $folder/$name"
    echo "  SHA256: $sha"
  done
  echo
  echo "[DryRun] Extract to / 압축 풀 위치: $LLAMA_DIR"
else
  for it in "${ITEMS[@]}"; do
    IFS='|' read -r kind name url size sha folder <<<"$it"
    mkdir -p "$folder"
    final="$folder/$name"
    part="$final.part"

    if [ -f "$final" ]; then
      if [ "$(file_size "$final")" = "$size" ]; then
        echo "Checking existing file / 기존 파일 확인 중: $name"
        got="$(sha256sum "$final" | cut -d' ' -f1)"
        if [ "$got" = "$sha" ]; then
          echo "  Already downloaded, hash matches; skipping. / 이미 받아져 있고 해시가 일치합니다. 건너뜁니다."
          continue
        fi
      fi
      echo "  Existing file is invalid; deleting it and downloading again."
      echo "  기존 파일이 올바르지 않아 지우고 다시 받습니다."
      rm -f "$final"
    fi

    if [ ! -f "$part" ] || [ "$(file_size "$part")" != "$size" ]; then
      echo "Downloading: $name ($((size / 1048576)) MB) / 내려받는 중: $name ($((size / 1048576)) MB)"
      curl -L --fail --retry 5 -C - -o "$part" "$url" || {
        echo "Error: download failed. Run again to resume. / 오류: 다운로드에 실패했습니다. 다시 실행하면 이어받습니다." >&2
        exit 1
      }
    fi

    echo "Verifying SHA256 / SHA256 확인 중: $name"
    got="$(sha256sum "$part" | cut -d' ' -f1)"
    if [ "$got" != "$sha" ]; then
      rm -f "$part"
      echo "Error: SHA256 mismatch for $name; the file was deleted. Please run again. (expected $sha, actual $got)" >&2
      echo "오류: $name 의 SHA256 이 일치하지 않아 파일을 지웠습니다. 다시 실행해 주세요. (기대값 $sha, 실제값 $got)" >&2
      exit 1
    fi
    mv -f "$part" "$final"
    echo "  Verified. / 확인 완료."
  done

  mkdir -p "$LLAMA_DIR"
  for it in "${ITEMS[@]}"; do
    IFS='|' read -r kind name url size sha folder <<<"$it"
    if [ "$kind" = "llama" ]; then
      echo "Extracting / 압축 해제 중: $name"
      tar xzf "$folder/$name" -C "$LLAMA_DIR"
    fi
  done
  echo "llama.cpp installed at / llama.cpp 설치 위치: $LLAMA_DIR"
fi

echo
echo "=== Done / 완료 ==="
echo "Start the server with the command below:"
echo "다음 명령으로 서버를 실행하세요:"
echo "  bash linux/run.sh 128k"
