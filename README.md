# local-bench-A4000

[local-bench.xyz](https://local-bench.xyz) 순위표 1·2위인 **Inkling 2 Mini UD-IQ1_M**과 **UD-IQ2_XXS**를 **RTX A4000 (VRAM 16GB, RAM 32GB)**에서 측정한 설정 그대로 받아서 실행하는 스크립트입니다.
llama.cpp `llama-server`를 쓰며, 실행하면 웹 채팅 화면과 OpenAI 호환 API가 함께 열립니다.

> 순위는 2026-12-11 기준입니다. 최신 순위와 측정값은 [local-bench.xyz](https://local-bench.xyz/ko/)에서 확인하세요.

## 1·2위 요약

| 순위 | 양자화 | 파일 크기 | 총점 | SWE-bench (100문항) |
|---|---|---|---|---|
| 1 | UD-IQ1_M | 8.0GB | 94.6 | 69/100 |
| 2 | UD-IQ2_XXS | 8.5GB | 94.4 | 68/100 |

- SWE-bench는 RTX 5090에서 잰 값입니다. 조건은 SWE-bench Verified 100문항(v2-100), mini-SWE-agent, 온도 1.0, 추론 강도 max, 문맥 208k, 과제 컨테이너 인터넷 차단입니다.
- 100문항이라 오차가 약 ±9점입니다. 두 양자화의 코딩 실력은 사실상 같다고 보시면 됩니다.

## A4000 문맥별 설정과 생성 속도

| 프로필 | 서버 문맥 `-c` | KV 캐시 | `-ub` | `--n-cpu-moe` | UD-IQ1_M | UD-IQ2_XXS |
|---|---|---|---|---|---|---|
| `32k` | 36,864 | f16 | 512 | 0 | ≈40.4 t/s | ≈39.7 t/s |
| `56k` | 61,440 | q8_0 | 512 | 0 | ≈37.7 t/s | ≈36.7 t/s |
| `128k` (기본) | 135,168 | q8_0 | 256 | 0 | ≈30.6 t/s | ≈30.5 t/s |
| `256k` | 266,240 | q8_0 | 128 | 0 | ≈23.0 t/s | ≈20.0 t/s |
| `384k` | 397,312 | q8_0 | 128 | 24 | A4000 값 없음 | A4000 값 없음 |

- 속도는 그 문맥 길이까지 대화가 쌓였을 때의 생성 속도입니다. 빈 대화에서는 둘 다 약 47 t/s입니다(≈47.8 / ≈47.2).
- **≈ 표시는 추정값입니다.** RTX 5080·RTX 5060 Ti에서 같은 설정으로 잰 값을 A4000 비율로 환산했습니다. 이 비율은 A4000과 각 카드에서 같은 설정을 모두 잰 짝에서 구했습니다.
- `384k`는 모델 일부(MoE 전문가 24층)를 시스템 RAM에 둡니다. RTX 5060 Ti에서 7.3 t/s로 잰 것이 전부라, 매우 느리다고 보시면 됩니다.
- UD-IQ2_XXS를 `256k`로 띄울 때 VRAM이 모자라면 `-CpuMoe 3`을 붙이세요(RTX 5080에서는 3층을 RAM으로 옮겨야 들어갔습니다).
- 측정은 모두 온도 제한 없이 했습니다. 아래 75°C 제한을 걸면 카드가 뜨거워질 때 속도가 이보다 낮아질 수 있습니다.

모든 프로필에 공통으로 들어가는 옵션은 다음과 같습니다.
`-ngl 99 -fa on --jinja -np 1 -t 8 --temp 1.0 --top-p 1.0 --top-k 0 --min-p 0 --chat-template-kwargs {"reasoning_effort":"max"}`
샘플링과 추론 강도는 SWE-bench를 잰 조건과 같습니다.

## 준비물

- Windows 10/11 64비트 또는 Linux x64
- NVIDIA RTX A4000 (다른 16GB 카드도 같은 설정으로 돌아가지만 속도는 다릅니다)
- 시스템 RAM 32GB
- 디스크 여유: 모델 하나에 약 9GB, llama.cpp에 약 2GB(받은 압축 파일과 푼 파일 포함)
- NVIDIA 드라이버: `nvidia-smi` 오른쪽 위의 **CUDA Version**이 Windows는 12.4 이상, Linux는 12.8 이상이어야 합니다.

## Windows에서 쓰기

1. 이 저장소를 받습니다(초록색 **Code** 버튼 → **Download ZIP** 후 압축 풀기, 또는 `git clone`).
2. 폴더에서 `install.bat`을 두 번 누릅니다. 기본으로 UD-IQ1_M을 받습니다.
   둘 다 받거나 2위만 받으려면 PowerShell에서 실행합니다.

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Model both
   ```

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Model iq2xxs
   ```

3. `run.bat`을 두 번 누르면 UD-IQ1_M을 `128k` 프로필로 띄웁니다. 다른 조합은 이렇게 실행합니다.

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\run.ps1 -Model iq2xxs -Context 56k
   ```

4. 브라우저에서 `http://127.0.0.1:8080`을 열면 채팅 화면이 나옵니다. 다른 프로그램에서는 OpenAI 호환 주소 `http://127.0.0.1:8080/v1`을 쓰면 됩니다.

`run.ps1` 옵션: `-Model iq1m|iq2xxs`, `-Context 32k|56k|128k|256k|384k`, `-Port 8080`, `-Threads 8`, `-CpuMoe N`, `-Effort max`(빈 값이면 템플릿 기본값), `-DryRun`(실행할 명령만 보여 줌).

## Linux에서 쓰기

```bash
bash linux/install.sh both        # iq1m | iq2xxs | both
bash linux/run.sh iq1m 128k       # 모델, 프로필
```

환경 변수로 `PORT`, `THREADS`, `CPU_MOE`, `EFFORT`, `DRY_RUN=1`을 바꿀 수 있습니다.

## 받는 파일과 무결성 확인

스크립트는 아래 파일만 공식 주소에서 받고, SHA-256이 맞는지 확인한 뒤에만 씁니다.

| 파일 | 출처 | SHA-256 |
|---|---|---|
| `llama-b12810-bin-win-cuda-12.4-x64.zip` | [ggml-org/llama.cpp b12810](https://github.com/ggml-org/llama.cpp/releases/tag/b12810) | `681f8e58…b97a465` |
| `cudart-llama-bin-win-cuda-12.4-x64.zip` | 같은 릴리스 | `8c79a9b2…32ae1d6` |
| `llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz` | 같은 릴리스 | `896094e7…43efdc55` |
| `cudart-llama-b12810-bin-ubuntu-cuda-12.8-x64.tar.gz` | 같은 릴리스 | `ec312336…077f0818` |
| `Inkling-2-Mini-UD-IQ1_M.gguf` | [unsloth/Inkling-2-Mini-GGUF](https://huggingface.co/unsloth/Inkling-2-Mini-GGUF) 리비전 `8078d149` | `af7b45e1…ef11a514a` |
| `Inkling-2-Mini-UD-IQ2_XXS.gguf` | 같은 저장소·리비전 | `2f953a44…fd907c544` |

- 전체 SHA-256 값은 `install.ps1`과 `linux/install.sh` 안에 있습니다.
- llama.cpp는 측정에 쓴 것과 같은 판(b12810)입니다. 측정은 Linux 빌드로 했으므로, Windows 빌드는 속도가 조금 다를 수 있습니다.
- 모델 파일은 측정 때와 같은 Hugging Face 리비전으로 고정했습니다.
- 이 저장소에는 모델 파일과 llama.cpp 실행 파일이 들어 있지 않습니다. 각 파일은 원래 배포처의 라이선스를 따릅니다.

## GPU 온도 75°C 제한 (MSI Afterburner)

[docs/afterburner-75c.md](docs/afterburner-75c.md)에 MSI Afterburner로 온도 제한을 거는 방법을 정리했습니다.
Afterburner는 MSI가 배포하는 프로그램이라 이 저장소에 넣지 않았습니다. 안내 문서의 공식 페이지에서 받으세요.

## 라이선스와 출처 표시

이 저장소의 스크립트와 문서는 [MIT License](LICENSE)입니다.
설정이나 측정값을 다른 곳에 쓰실 때 [local-bench.xyz](https://local-bench.xyz) 링크를 남겨 주시면 고맙겠습니다.

---

## English

Scripts to download and run the top two Inkling 2 Mini quants on [local-bench.xyz](https://local-bench.xyz) (**UD-IQ1_M**, **UD-IQ2_XXS**) on an **RTX A4000 (16 GB VRAM, 32 GB RAM)** with the measured llama.cpp `llama-server` settings.

- Windows: run `install.bat`, then `run.bat` (UD-IQ1_M, 128k profile). For other options: `run.ps1 -Model iq1m|iq2xxs -Context 32k|56k|128k|256k|384k`.
- Linux: `bash linux/install.sh both`, then `bash linux/run.sh iq1m 128k`.
- Web UI at `http://127.0.0.1:8080`, OpenAI-compatible API at `http://127.0.0.1:8080/v1`.
- Downloads are pinned (llama.cpp b12810, Hugging Face revision `8078d149`) and SHA-256 checked.
- Speeds marked ≈ are estimates converted from RTX 5080 / RTX 5060 Ti measurements. SWE-bench scores (69/100, 68/100) were measured on an RTX 5090 (±9 points for 100 tasks).
- Optional: limit the GPU to 75 °C with MSI Afterburner, see [docs/afterburner-75c.md](docs/afterburner-75c.md) (Korean).
- MIT License. A link back to local-bench.xyz is appreciated.
