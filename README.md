# local-bench-A4000

**[English](#english) | [한국어](#한국어)**

---

## English

Scripts to download and run **Inkling 2 Mini UD-IQ1_M**, the #1 quant on the [local-bench.xyz](https://local-bench.xyz) leaderboard, on an **RTX A4000 (16 GB VRAM, 32 GB RAM)** with the exact settings that were measured.
It uses llama.cpp's `llama-server`, which gives you a web chat UI and an OpenAI-compatible API.

> Ranking as of 2026-12-11. See [local-bench.xyz](https://local-bench.xyz/en/) for the latest ranking and measurements.

### Summary

| Rank | Quant | File size | Overall score | SWE-bench (100 tasks) |
|---|---|---|---|---|
| 1 | UD-IQ1_M | 8.0 GB | 94.6 | 69/100 |

- The SWE-bench score was measured on an RTX 5090: SWE-bench Verified 100-task subset (v2-100), mini-SWE-agent, temperature 1.0, reasoning effort max, 208k context, internet blocked inside the task containers.
- With 100 tasks the margin of error is about ±9 points.

### A4000 settings and generation speed by context length

| Profile | Server context `-c` | KV cache | `-ub` | `--n-cpu-moe` | Generation speed |
|---|---|---|---|---|---|
| `32k` | 36,864 | f16 | 512 | 0 | ≈40.4 t/s |
| `56k` | 61,440 | q8_0 | 512 | 0 | ≈37.7 t/s |
| `128k` (default) | 135,168 | q8_0 | 256 | 0 | ≈30.6 t/s |
| `256k` | 266,240 | q8_0 | 128 | 0 | ≈23.0 t/s |
| `384k` | 397,312 | q8_0 | 128 | 24 | no A4000 value |

- Speed is the generation speed once the conversation has filled up to that context length. With an empty conversation it is ≈47.8 t/s.
- **Values marked ≈ are estimates.** They were measured with the same settings on an RTX 5080 and converted to the A4000 using a ratio. The ratio comes from pairs where both the A4000 and that card were measured with identical settings.
- `384k` keeps part of the model (MoE experts of 24 layers) in system RAM. The only measurement is 7.3 t/s on an RTX 5060 Ti, so expect it to be very slow.
- All measurements were taken without a temperature limit. If you apply the 75 °C limit below, speed may drop when the card gets hot.

Options shared by every profile:
`-ngl 99 -fa on --jinja -np 1 -t 8 --temp 1.0 --top-p 1.0 --top-k 0 --min-p 0 --chat-template-kwargs {"reasoning_effort":"max"}`
Sampling and reasoning effort match the SWE-bench measurement.

### Requirements

- Windows 10/11 64-bit or Linux x64
- NVIDIA RTX A4000 (other 16 GB cards run the same settings, but speeds differ)
- 32 GB system RAM
- Free disk space: about 9 GB for the model and about 2 GB for llama.cpp (archives plus extracted files)
- NVIDIA driver: the **CUDA Version** shown at the top right of `nvidia-smi` must be 12.4 or higher on Windows, 12.8 or higher on Linux.

### Windows

1. Download this repository (green **Code** button → **Download ZIP**, then unzip, or `git clone`).
2. Double-click `install.bat`. It downloads llama.cpp and the UD-IQ1_M model.
3. Double-click `run.bat`. It starts the server with the `128k` profile. To pick another profile, run:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\run.ps1 -Context 56k
   ```

4. Open `http://127.0.0.1:8080` in a browser for the chat UI. Other programs can use the OpenAI-compatible base URL `http://127.0.0.1:8080/v1`.

`run.ps1` options: `-Context 32k|56k|128k|256k|384k`, `-Port 8080`, `-Threads 8`, `-CpuMoe N`, `-Effort max` (an empty value uses the template default), `-DryRun` (print the command without running it).

The scripts print their messages in English and Korean.

### Linux

```bash
bash linux/install.sh
bash linux/run.sh 128k        # 32k | 56k | 128k | 256k | 384k
```

You can override `PORT`, `THREADS`, `CPU_MOE`, `EFFORT` and `DRY_RUN=1` with environment variables.

### What gets downloaded

The scripts download only these files from their official locations and use them only after the SHA-256 matches.

| File | Source | SHA-256 |
|---|---|---|
| `llama-b12810-bin-win-cuda-12.4-x64.zip` | [ggml-org/llama.cpp b12810](https://github.com/ggml-org/llama.cpp/releases/tag/b12810) | `681f8e58…91b97a465` |
| `cudart-llama-bin-win-cuda-12.4-x64.zip` | same release | `8c79a9b2…e32ae1d6` |
| `llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz` | same release | `896094e7…43efdc55` |
| `cudart-llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz` | same release | `ec312336…077f0818` |
| `Inkling-2-Mini-UD-IQ1_M.gguf` | [unsloth/Inkling-2-Mini-GGUF](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF), revision `8078d149` | `af7b45e1…ef11a514a` |

- The full SHA-256 values are in `install.ps1` and `linux/install.sh`.
- llama.cpp is the same version (b12810) used for the measurements. The measurements used the Linux build, so the Windows build may differ slightly in speed.
- The model file is pinned to the same Hugging Face revision used for the measurements.
- This repository does not contain the model file or the llama.cpp binaries. Each follows the license of its original distributor.

### Limiting the GPU to 75 °C (MSI Afterburner)

[docs/afterburner-75c.md](docs/afterburner-75c.md) explains how to set a 75 °C temperature limit with MSI Afterburner (in English and Korean).
Afterburner is distributed by MSI, so it is not included here. Download it from the official page linked in the guide.

### License and attribution

The scripts and documents in this repository are under the [MIT License](LICENSE).
If you use these settings or numbers elsewhere, a link back to [local-bench.xyz](https://local-bench.xyz) is appreciated.

---

## 한국어

[local-bench.xyz](https://local-bench.xyz) 순위표 1위인 **Inkling 2 Mini UD-IQ1_M**을 **RTX A4000 (VRAM 16GB, RAM 32GB)**에서 측정한 설정 그대로 받아서 실행하는 스크립트입니다.
llama.cpp `llama-server`를 쓰며, 실행하면 웹 채팅 화면과 OpenAI 호환 API가 함께 열립니다.

> 순위는 2026-12-11 기준입니다. 최신 순위와 측정값은 [local-bench.xyz](https://local-bench.xyz/ko/)에서 확인하세요.

### 요약

| 순위 | 양자화 | 파일 크기 | 총점 | SWE-bench (100문항) |
|---|---|---|---|---|
| 1 | UD-IQ1_M | 8.0GB | 94.6 | 69/100 |

- SWE-bench는 RTX 5090에서 잰 값입니다. 조건은 SWE-bench Verified 100문항(v2-100), mini-SWE-agent, 온도 1.0, 추론 강도 max, 문맥 208k, 과제 컨테이너 인터넷 차단입니다.
- 100문항이라 오차가 약 ±9점입니다.

### A4000 문맥별 설정과 생성 속도

| 프로필 | 서버 문맥 `-c` | KV 캐시 | `-ub` | `--n-cpu-moe` | 생성 속도 |
|---|---|---|---|---|---|
| `32k` | 36,864 | f16 | 512 | 0 | ≈40.4 t/s |
| `56k` | 61,440 | q8_0 | 512 | 0 | ≈37.7 t/s |
| `128k` (기본) | 135,168 | q8_0 | 256 | 0 | ≈30.6 t/s |
| `256k` | 266,240 | q8_0 | 128 | 0 | ≈23.0 t/s |
| `384k` | 397,312 | q8_0 | 128 | 24 | A4000 값 없음 |

- 속도는 그 문맥 길이까지 대화가 쌓였을 때의 생성 속도입니다. 빈 대화에서는 ≈47.8 t/s입니다.
- **≈ 표시는 추정값입니다.** RTX 5080에서 같은 설정으로 잰 값을 A4000 비율로 환산했습니다. 이 비율은 A4000과 그 카드에서 같은 설정을 모두 잰 짝에서 구했습니다.
- `384k`는 모델 일부(MoE 전문가 24층)를 시스템 RAM에 둡니다. RTX 5060 Ti에서 7.3 t/s로 잰 것이 전부라, 매우 느리다고 보시면 됩니다.
- 측정은 모두 온도 제한 없이 했습니다. 아래 75°C 제한을 걸면 카드가 뜨거워질 때 속도가 이보다 낮아질 수 있습니다.

모든 프로필에 공통으로 들어가는 옵션은 다음과 같습니다.
`-ngl 99 -fa on --jinja -np 1 -t 8 --temp 1.0 --top-p 1.0 --top-k 0 --min-p 0 --chat-template-kwargs {"reasoning_effort":"max"}`
샘플링과 추론 강도는 SWE-bench를 잰 조건과 같습니다.

### 준비물

- Windows 10/11 64비트 또는 Linux x64
- NVIDIA RTX A4000 (다른 16GB 카드도 같은 설정으로 돌아가지만 속도는 다릅니다)
- 시스템 RAM 32GB
- 디스크 여유: 모델에 약 9GB, llama.cpp에 약 2GB(받은 압축 파일과 푼 파일 포함)
- NVIDIA 드라이버: `nvidia-smi` 오른쪽 위의 **CUDA Version**이 Windows는 12.4 이상, Linux는 12.8 이상이어야 합니다.

### Windows에서 쓰기

1. 이 저장소를 받습니다(초록색 **Code** 버튼 → **Download ZIP** 후 압축 풀기, 또는 `git clone`).
2. `install.bat`을 두 번 누릅니다. llama.cpp와 UD-IQ1_M 모델을 받습니다.
3. `run.bat`을 두 번 누르면 `128k` 프로필로 서버가 뜹니다. 다른 프로필은 이렇게 실행합니다.

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\run.ps1 -Context 56k
   ```

4. 브라우저에서 `http://127.0.0.1:8080`을 열면 채팅 화면이 나옵니다. 다른 프로그램에서는 OpenAI 호환 주소 `http://127.0.0.1:8080/v1`을 쓰면 됩니다.

`run.ps1` 옵션: `-Context 32k|56k|128k|256k|384k`, `-Port 8080`, `-Threads 8`, `-CpuMoe N`, `-Effort max`(빈 값이면 템플릿 기본값), `-DryRun`(실행할 명령만 보여 줌).

스크립트 메시지는 영어와 한국어로 함께 나옵니다.

### Linux에서 쓰기

```bash
bash linux/install.sh
bash linux/run.sh 128k        # 32k | 56k | 128k | 256k | 384k
```

환경 변수로 `PORT`, `THREADS`, `CPU_MOE`, `EFFORT`, `DRY_RUN=1`을 바꿀 수 있습니다.

### 받는 파일과 무결성 확인

스크립트는 아래 파일만 공식 주소에서 받고, SHA-256이 맞는지 확인한 뒤에만 씁니다.

| 파일 | 출처 | SHA-256 |
|---|---|---|
| `llama-b12810-bin-win-cuda-12.4-x64.zip` | [ggml-org/llama.cpp b12810](https://github.com/ggml-org/llama.cpp/releases/tag/b12810) | `681f8e58…91b97a465` |
| `cudart-llama-bin-win-cuda-12.4-x64.zip` | 같은 릴리스 | `8c79a9b2…e32ae1d6` |
| `llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz` | 같은 릴리스 | `896094e7…43efdc55` |
| `cudart-llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz` | 같은 릴리스 | `ec312336…077f0818` |
| `Inkling-2-Mini-UD-IQ1_M.gguf` | [unsloth/Inkling-2-Mini-GGUF](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF) 리비전 `8078d149` | `af7b45e1…ef11a514a` |

- 전체 SHA-256 값은 `install.ps1`과 `linux/install.sh` 안에 있습니다.
- llama.cpp는 측정에 쓴 것과 같은 판(b12810)입니다. 측정은 Linux 빌드로 했으므로, Windows 빌드는 속도가 조금 다를 수 있습니다.
- 모델 파일은 측정 때와 같은 Hugging Face 리비전으로 고정했습니다.
- 이 저장소에는 모델 파일과 llama.cpp 실행 파일이 들어 있지 않습니다. 각 파일은 원래 배포처의 라이선스를 따릅니다.

### GPU 온도 75°C 제한 (MSI Afterburner)

[docs/afterburner-75c.md](docs/afterburner-75c.md)에 MSI Afterburner로 온도 제한을 거는 방법을 영어와 한국어로 정리했습니다.
Afterburner는 MSI가 배포하는 프로그램이라 이 저장소에 넣지 않았습니다. 안내 문서의 공식 페이지에서 받으세요.

### 라이선스와 출처 표시

이 저장소의 스크립트와 문서는 [MIT License](LICENSE)입니다.
설정이나 측정값을 다른 곳에 쓰실 때 [local-bench.xyz](https://local-bench.xyz) 링크를 남겨 주시면 고맙겠습니다.
