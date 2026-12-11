# Inkling 2 Mini UD-IQ1_M (RTX A4000) install: downloads llama.cpp b12810 and the GGUF model, then verifies them with SHA256.
# Inkling 2 Mini UD-IQ1_M (RTX A4000) 설치: llama.cpp b12810 과 GGUF 모델을 내려받고 SHA256 으로 검증합니다.
# https://local-bench.xyz
# MIT License
[CmdletBinding()]
param(
    [string]$Dir = $PSScriptRoot,
    [switch]$SkipLlama,
    [switch]$SkipModel,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

function Stop-Script([string]$Message) {
    Write-Host ('Error / 오류: ' + $Message) -ForegroundColor Red
    exit 1
}

if ([string]::IsNullOrEmpty($Dir)) { $Dir = (Get-Location).Path }
$Dir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Dir)

$LlamaTag = 'b12810'
$HfRevision = '8078d149286eec7193795413b9e0643da6d11fa1'
$GB = 1073741824

$LlamaDir = Join-Path (Join-Path $Dir 'llama.cpp') $LlamaTag
$ModelDir = Join-Path $Dir 'models'
$DownloadDir = Join-Path $Dir 'downloads'

$llamaBase = 'https://github.com/ggml-org/llama.cpp/releases/download/' + $LlamaTag + '/'
$llamaFiles = @(
    @{ Name = 'llama-b12810-bin-win-cuda-12.4-x64.zip'; Size = 370203512; Sha = '681f8e58bded61b1a9cba7e4f1c2ee9c3c91edc38c8e6aeb993c45691b97a465' },
    @{ Name = 'cudart-llama-bin-win-cuda-12.4-x64.zip'; Size = 391443627; Sha = '8c79a9b226de4b3cacfd1f83d24f962d0773be79f1e7b75c6af4ded7e32ae1d6' }
)
$modelFile = @{ Name = 'Inkling-2-Mini-UD-IQ1_M.gguf'; Size = 8024442304; Sha = 'af7b45e1c0097fb2602d4c69abf72a009cad78e54201da2265853f5ef11a514a' }
$hfBase = 'https://huggingface.co/unsloth/Inkling-2-Mini-GGUF/resolve/' + $HfRevision + '/'

# 받을 파일 목록
$items = @()
if (-not $SkipLlama) {
    foreach ($f in $llamaFiles) {
        $items += [pscustomobject]@{
            Kind = 'llama'; Name = $f.Name; Url = $llamaBase + $f.Name
            Path = (Join-Path $DownloadDir $f.Name); Size = [int64]$f.Size; Sha = $f.Sha
        }
    }
}
if (-not $SkipModel) {
    $f = $modelFile
    $items += [pscustomobject]@{
        Kind = 'model'; Name = $f.Name; Url = $hfBase + $f.Name
        Path = (Join-Path $ModelDir $f.Name); Size = [int64]$f.Size; Sha = $f.Sha
    }
}

Write-Host '=== Inkling 2 Mini UD-IQ1_M (A4000) install / 설치 ==='
if ($DryRun) { Write-Host '[DryRun] Nothing is downloaded; plan only. / 아무것도 내려받지 않고, 계획만 출력합니다.' -ForegroundColor Yellow }
Write-Host ('Install folder / 설치 폴더: ' + $Dir)

# GPU 정보
$smi = Get-Command nvidia-smi -ErrorAction SilentlyContinue
if ($smi) {
    try {
        $gpuLines = @(& nvidia-smi '--query-gpu=name,memory.total,driver_version' '--format=csv,noheader')
        foreach ($line in $gpuLines) { Write-Host ('GPU: ' + $line) }
        if (-not (($gpuLines -join ' ') -match 'A4000')) {
            Write-Host 'Note: this is not an RTX A4000. Results are based on an A4000 (16 GB), so speed and memory headroom may differ.'
            Write-Host '참고: RTX A4000 이 아닙니다. 측정 결과는 A4000(16 GB) 기준이라 속도와 메모리 여유가 다를 수 있습니다.'
        }
    }
    catch {
        Write-Host 'Warning: nvidia-smi failed to run. Check your GPU driver.' -ForegroundColor Yellow
        Write-Host '경고: nvidia-smi 실행에 실패했습니다. GPU 드라이버를 확인하세요.' -ForegroundColor Yellow
    }
}
else {
    Write-Host 'Warning: nvidia-smi was not found. Check that the NVIDIA driver is installed.' -ForegroundColor Yellow
    Write-Host '경고: nvidia-smi 를 찾지 못했습니다. NVIDIA 드라이버가 설치되어 있는지 확인하세요.' -ForegroundColor Yellow
}

# 필요한 디스크 공간 계산
$need = [int64]0
foreach ($it in $items) {
    $done = (Test-Path -LiteralPath $it.Path) -and ((Get-Item -LiteralPath $it.Path).Length -eq $it.Size)
    if (-not $done) { $need += $it.Size }
}
$need += $GB
try {
    $root = [System.IO.Path]::GetPathRoot($Dir)
    if ($root -and -not $root.StartsWith('\\')) {
        $free = (New-Object System.IO.DriveInfo($root)).AvailableFreeSpace
        Write-Host ('Free disk space: {0:N1} GB (needed: about {1:N1} GB) / 디스크 여유 공간: {0:N1} GB (필요: 약 {1:N1} GB)' -f ($free / $GB), ($need / $GB))
        if ($free -lt $need) {
            Write-Host 'Warning: free disk space may be insufficient. Use -Dir to choose another drive.' -ForegroundColor Yellow
            Write-Host '경고: 디스크 여유 공간이 부족할 수 있습니다. -Dir 로 다른 드라이브를 지정하세요.' -ForegroundColor Yellow
        }
    }
}
catch {
    Write-Host 'Note: could not check free disk space. / 참고: 디스크 여유 공간을 확인하지 못했습니다.'
}

if ($DryRun) {
    foreach ($it in $items) {
        Write-Host ''
        Write-Host ('[DryRun] File to download / 받을 파일: {0} ({1:N2} GB)' -f $it.Name, ($it.Size / $GB))
        Write-Host ('  URL / 주소: ' + $it.Url)
        Write-Host ('  Saved to / 저장: ' + $it.Path)
        Write-Host ('  SHA256: ' + $it.Sha)
    }
    if (-not $SkipLlama) {
        Write-Host ''
        Write-Host ('[DryRun] Extract to / 압축 풀 위치: ' + $LlamaDir)
    }
}
else {
    function Save-Verified($Item) {
        $final = $Item.Path
        $part = $final + '.part'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $final) | Out-Null

        if (Test-Path -LiteralPath $final) {
            if ((Get-Item -LiteralPath $final).Length -eq $Item.Size) {
                Write-Host ('Checking existing file / 기존 파일 확인 중: ' + $Item.Name)
                $h = (Get-FileHash -LiteralPath $final -Algorithm SHA256).Hash
                if ($h -eq $Item.Sha) {
                    Write-Host '  Already downloaded, hash matches; skipping. / 이미 받아져 있고 해시가 일치합니다. 건너뜁니다.'
                    return
                }
            }
            Write-Host '  Existing file is invalid; deleting it and downloading again.'
            Write-Host '  기존 파일이 올바르지 않아 지우고 다시 받습니다.'
            Remove-Item -LiteralPath $final -Force
        }

        $partComplete = (Test-Path -LiteralPath $part) -and ((Get-Item -LiteralPath $part).Length -eq $Item.Size)
        if (-not $partComplete) {
            Write-Host ('Downloading: {0} ({1:N2} GB) / 내려받는 중: {0} ({1:N2} GB)' -f $Item.Name, ($Item.Size / $GB))
            $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
            if ($curl) {
                & curl.exe -L --fail --retry 5 -C - -o $part $Item.Url
                if ($LASTEXITCODE -ne 0) {
                    Stop-Script ("Download failed (curl exit code {0}). Run again to resume.`n다운로드에 실패했습니다 (curl 종료 코드 {0}). 다시 실행하면 이어받습니다." -f $LASTEXITCODE)
                }
            }
            else {
                Write-Host '  curl.exe not found; using Invoke-WebRequest (no resume, no progress display).'
                Write-Host '  curl.exe 가 없어 Invoke-WebRequest 로 받습니다 (이어받기 불가, 진행률 표시 없음).'
                if (Test-Path -LiteralPath $part) { Remove-Item -LiteralPath $part -Force }
                $oldPref = $ProgressPreference
                $ProgressPreference = 'SilentlyContinue'
                try {
                    Invoke-WebRequest -Uri $Item.Url -OutFile $part -UseBasicParsing
                }
                finally {
                    $ProgressPreference = $oldPref
                }
            }
        }

        Write-Host ('Verifying SHA256 / SHA256 확인 중: ' + $Item.Name)
        $hash = (Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash
        if ($hash -ne $Item.Sha) {
            Remove-Item -LiteralPath $part -Force
            Stop-Script ("SHA256 mismatch for {0}; the file was deleted. Please run again. (expected {1}, actual {2})`n{0} 의 SHA256 이 일치하지 않아 파일을 지웠습니다. 다시 실행해 주세요. (기대값 {1}, 실제값 {2})" -f $Item.Name, $Item.Sha, $hash)
        }
        Move-Item -LiteralPath $part -Destination $final -Force
        Write-Host '  Verified. / 확인 완료.'
    }

    foreach ($it in $items) { Save-Verified $it }

    if (-not $SkipLlama) {
        New-Item -ItemType Directory -Force -Path $LlamaDir | Out-Null
        foreach ($it in ($items | Where-Object { $_.Kind -eq 'llama' })) {
            Write-Host ('Extracting / 압축 해제 중: ' + $it.Name)
            Expand-Archive -LiteralPath $it.Path -DestinationPath $LlamaDir -Force
        }
        Write-Host ('llama.cpp installed at / llama.cpp 설치 위치: ' + $LlamaDir)
    }
}

Write-Host ''
Write-Host '=== Done / 완료 ===' -ForegroundColor Green
Write-Host 'Start the server with the command below (or run.bat):'
Write-Host '다음 명령으로 서버를 실행하세요 (또는 run.bat):'
Write-Host '  .\run.ps1 -Context 128k'
