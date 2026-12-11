# local-bench-A4000

Scripts to download and run **Inkling 2 Mini UD-IQ1_M**, the #1 quant on the [local-bench.xyz](https://local-bench.xyz) leaderboard, on an **RTX A4000 (16 GB VRAM, 32 GB RAM)** with the exact settings that were measured.
It uses llama.cpp's `llama-server`, which gives you a web chat UI and an OpenAI-compatible API.

> Ranking as of 2026-12-11. See [local-bench.xyz](https://local-bench.xyz/en/) for the latest ranking and measurements.

## Summary

| Rank | Quant | File size | Overall score | SWE-bench (100 tasks) |
|---|---|---|---|---|
| 1 | UD-IQ1_M | 8.0 GB | 94.6 | 69/100 |

- The SWE-bench score was measured on an RTX 5090: SWE-bench Verified 100-task subset (v2-100), mini-SWE-agent, temperature 1.0, reasoning effort max, 208k context, internet blocked inside the task containers.
- With 100 tasks the margin of error is about ±9 points.

## A4000 settings and generation speed by context length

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

## Requirements

- Windows 10/11 64-bit or Linux x64
- NVIDIA RTX A4000 (other 16 GB cards run the same settings, but speeds differ)
- 32 GB system RAM
- Free disk space: about 9 GB for the model and about 2 GB for llama.cpp (archives plus extracted files)
- NVIDIA driver: the **CUDA Version** shown at the top right of `nvidia-smi` must be 12.4 or higher on Windows, 12.8 or higher on Linux.

## Windows

1. Download this repository (green **Code** button → **Download ZIP**, then unzip, or `git clone`).
2. Double-click `install.bat`. It downloads llama.cpp and the UD-IQ1_M model.
3. Double-click `run.bat`. It starts the server with the `128k` profile. To pick another profile, run:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\run.ps1 -Context 56k
   ```

4. Open `http://127.0.0.1:8080` in a browser for the chat UI. Other programs can use the OpenAI-compatible base URL `http://127.0.0.1:8080/v1`.

`run.ps1` options: `-Context 32k|56k|128k|256k|384k`, `-Port 8080`, `-Threads 8`, `-CpuMoe N`, `-Effort max` (an empty value uses the template default), `-DryRun` (print the command without running it).

The scripts print their messages in Korean.

## Linux

```bash
bash linux/install.sh
bash linux/run.sh 128k        # 32k | 56k | 128k | 256k | 384k
```

You can override `PORT`, `THREADS`, `CPU_MOE`, `EFFORT` and `DRY_RUN=1` with environment variables.

## What gets downloaded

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

## Limiting the GPU to 75 °C (MSI Afterburner)

[docs/afterburner-75c.md](docs/afterburner-75c.md) explains how to set a 75 °C temperature limit with MSI Afterburner (written in Korean).
Afterburner is distributed by MSI, so it is not included here. Download it from the official page linked in the guide.

## License and attribution

The scripts and documents in this repository are under the [MIT License](LICENSE).
If you use these settings or numbers elsewhere, a link back to [local-bench.xyz](https://local-bench.xyz) is appreciated.
