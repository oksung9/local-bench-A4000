#!/usr/bin/env bash
# Inkling 2 Mini UD-IQ1_M (RTX A4000) run: starts llama.cpp llama-server with the exact settings used for the measurements.
# Inkling 2 Mini UD-IQ1_M (RTX A4000) 실행: 측정에 쓴 설정 그대로 llama.cpp llama-server 를 띄웁니다.
# https://local-bench.xyz
# MIT License
# Usage: ./run.sh [32k|56k|128k|256k|384k]
# 사용법: ./run.sh [32k|56k|128k|256k|384k]
# Environment variables: PORT HOST THREADS CPU_MOE EFFORT SERVER_EXE MODEL_PATH DRY_RUN DIR
# 환경변수: PORT HOST THREADS CPU_MOE EFFORT SERVER_EXE MODEL_PATH DRY_RUN DIR
set -euo pipefail

MODEL="iq1m"
MODEL_FILE="Inkling-2-Mini-UD-IQ1_M.gguf"
CONTEXT="${1:-128k}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIR="${DIR:-$(dirname "$SCRIPT_DIR")}"
PORT="${PORT:-8080}"
HOST="${HOST:-127.0.0.1}"
THREADS="${THREADS:-8}"
CPU_MOE="${CPU_MOE:--1}"
EFFORT="${EFFORT-max}"
SERVER_EXE="${SERVER_EXE:-}"
MODEL_PATH="${MODEL_PATH:-}"
DRY_RUN="${DRY_RUN:-0}"

# 컨텍스트 프로필: ctx, KV 캐시 양자화(1이면 q8_0), ubatch, n-cpu-moe
case "$CONTEXT" in
  32k)  CTX=36864;  Q8=0; UB=512; MOE=0 ;;
  56k)  CTX=61440;  Q8=1; UB=512; MOE=0 ;;
  128k) CTX=135168; Q8=1; UB=256; MOE=0 ;;
  256k) CTX=266240; Q8=1; UB=128; MOE=0 ;;
  384k) CTX=397312; Q8=1; UB=128; MOE=24 ;;
  *) echo "Error: context must be one of 32k, 56k, 128k, 256k, 384k." >&2
     echo "오류: 컨텍스트는 32k, 56k, 128k, 256k, 384k 중 하나여야 합니다." >&2; exit 1 ;;
esac
if [ "$CPU_MOE" -ge 0 ] 2>/dev/null; then MOE="$CPU_MOE"; fi

LLAMA_ROOT="$DIR/llama.cpp/b12810"

# 실행 파일과 모델 위치 찾기
if [ -z "$SERVER_EXE" ]; then
  if [ -d "$LLAMA_ROOT" ]; then
    SERVER_EXE="$(find "$LLAMA_ROOT" -name llama-server -type f | head -1 || true)"
  fi
  if [ -z "$SERVER_EXE" ]; then
    if [ "$DRY_RUN" = "1" ]; then
      echo "llama-server not found (continuing because of DRY_RUN). Run install.sh first." >&2
      echo "llama-server 를 찾지 못했습니다 (DRY_RUN 이라 계속 진행합니다). install.sh 를 먼저 실행하세요." >&2
      SERVER_EXE="$LLAMA_ROOT/llama-server"
    else
      echo "Error: llama-server not found. Please run linux/install.sh first. / 오류: llama-server 를 찾지 못했습니다. 먼저 linux/install.sh 를 실행해 주세요." >&2
      exit 1
    fi
  fi
elif [ ! -e "$SERVER_EXE" ] && [ "$DRY_RUN" != "1" ]; then
  echo "Error: SERVER_EXE file does not exist / 오류: SERVER_EXE 파일이 없습니다: $SERVER_EXE" >&2
  exit 1
fi

if [ -z "$MODEL_PATH" ]; then
  MODEL_PATH="$DIR/models/$MODEL_FILE"
fi
if [ ! -f "$MODEL_PATH" ]; then
  if [ "$DRY_RUN" = "1" ]; then
    echo "Model file not found yet (continuing because of DRY_RUN): $MODEL_PATH" >&2
    echo "모델 파일이 아직 없습니다 (DRY_RUN 이라 계속 진행합니다): $MODEL_PATH" >&2
  else
    echo "Error: model file not found: $MODEL_PATH Please run linux/install.sh first." >&2
    echo "오류: 모델 파일을 찾지 못했습니다: $MODEL_PATH 먼저 linux/install.sh 를 실행해 주세요." >&2
    exit 1
  fi
fi

# 공유 라이브러리 경로 (CUDA 런타임 포함)
if [ -d "$LLAMA_ROOT" ]; then
  LIBS="$(find "$LLAMA_ROOT" -name '*.so*' -type f -printf '%h\n' 2>/dev/null | sort -u | paste -sd: - || true)"
  if [ -n "$LIBS" ]; then
    export LD_LIBRARY_PATH="$LIBS${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  fi
fi

# 인자 목록 (순서 고정)
ARGS=(-m "$MODEL_PATH" --alias "inkling-2-mini-$MODEL"
      -c "$CTX" -ngl 99 -fa on --jinja -np 1
      -t "$THREADS" -ub "$UB")
if [ "$Q8" = "1" ]; then ARGS+=(-ctk q8_0 -ctv q8_0); fi
if [ "$MOE" -gt 0 ]; then ARGS+=(--n-cpu-moe "$MOE"); fi
ARGS+=(--temp 1.0 --top-p 1.0 --top-k 0 --min-p 0)
if [ -n "$EFFORT" ]; then
  ARGS+=(--chat-template-kwargs "{\"reasoning_effort\":\"$EFFORT\"}")
fi
ARGS+=(--host "$HOST" --port "$PORT")

KV="f16"; if [ "$Q8" = "1" ]; then KV="q8_0"; fi
echo "=== Inkling 2 Mini UD-IQ1_M (A4000) starting server / 서버 실행 ==="
echo "Model / 모델: $MODEL ($(basename "$MODEL_PATH"))"
echo "Profile / 프로필: $CONTEXT (ctx $CTX, ubatch $UB, KV cache / KV 캐시 $KV, n-cpu-moe $MOE)"
echo "Web UI URL / 웹 UI 주소: http://$HOST:$PORT"
echo "OpenAI-compatible URL / OpenAI 호환 주소: http://$HOST:$PORT/v1"
if [ "$CONTEXT" = "384k" ]; then
  echo "Hint: with 384k, part of the model stays in system RAM, so it is slower."
  echo "힌트: 384k 는 모델 일부가 시스템 RAM 에 남아 있어 느립니다."
fi
echo
echo "Launch command / 실행 명령:"
printf '%q ' "$SERVER_EXE" "${ARGS[@]}"
echo

if [ "$DRY_RUN" = "1" ]; then
  echo
  echo "[DryRun] Exiting without launching. / 실행하지 않고 종료합니다."
  exit 0
fi

echo
echo "Starting the server. Press Ctrl+C to stop. / 서버를 시작합니다. 끝내려면 Ctrl+C 를 누르세요."
exec "$SERVER_EXE" "${ARGS[@]}"
