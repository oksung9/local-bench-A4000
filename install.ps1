# Inkling 2 Mini (RTX A4000) 설치: llama.cpp b12810 과 GGUF 모델을 내려받고 SHA256 으로 검증합니다.
# https://local-bench.xyz
# MIT License
[CmdletBinding()]
param(
    [ValidateSet('iq1m', 'iq2xxs', 'both')]
    [string]$Model = 'iq1m',
    [string]$Dir = $PSScriptRoot,
    [switch]$SkipLlama,
    [switch]$SkipModel,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

function Stop-Script([string]$Message) {
    Write-Host ('오류: ' + $Message) -ForegroundColor Red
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
$modelFiles = @{
    'iq1m'   = @{ Name = 'Inkling-2-Mini-UD-IQ1_M.gguf';   Size = 8024442304; Sha = 'af7b45e1c0097fb2602d4c69abf72a009cad78e54201da2265853f5ef11a514a' }
    'iq2xxs' = @{ Name = 'Inkling-2-Mini-UD-IQ2_XXS.gguf'; Size = 8486237632; Sha = '2f953a44281cf861b19ccfdb2ce65f7648e1e92bda4af3729893604fd907c544' }
}
$hfBase = 'https://huggingface.co/unsloth/Inkling-2-Mini-GGUF/resolve/' + $HfRevision + '/'

if ($Model -eq 'both') { $modelKeys = @('iq1m', 'iq2xxs') } else { $modelKeys = @($Model) }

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
    foreach ($k in $modelKeys) {
        $f = $modelFiles[$k]
        $items += [pscustomobject]@{
            Kind = 'model'; Name = $f.Name; Url = $hfBase + $f.Name
            Path = (Join-Path $ModelDir $f.Name); Size = [int64]$f.Size; Sha = $f.Sha
        }
    }
}

Write-Host '=== Inkling 2 Mini (A4000) 설치 ==='
if ($DryRun) { Write-Host '[DryRun] 아무것도 내려받지 않고, 계획만 출력합니다.' -ForegroundColor Yellow }
Write-Host ('설치 폴더: ' + $Dir)

# GPU 정보
$smi = Get-Command nvidia-smi -ErrorAction SilentlyContinue
if ($smi) {
    try {
        $gpuLines = @(& nvidia-smi '--query-gpu=name,memory.total,driver_version' '--format=csv,noheader')
        foreach ($line in $gpuLines) { Write-Host ('GPU: ' + $line) }
        if (-not (($gpuLines -join ' ') -match 'A4000')) {
            Write-Host '참고: RTX A4000 이 아닙니다. 측정 결과는 A4000(16 GB) 기준이라 속도와 메모리 여유가 다를 수 있습니다.'
        }
    }
    catch {
        Write-Host '경고: nvidia-smi 실행에 실패했습니다. GPU 드라이버를 확인하세요.' -ForegroundColor Yellow
    }
}
else {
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
        Write-Host ('디스크 여유 공간: {0:N1} GB (필요: 약 {1:N1} GB)' -f ($free / $GB), ($need / $GB))
        if ($free -lt $need) {
            Write-Host '경고: 디스크 여유 공간이 부족할 수 있습니다. -Dir 로 다른 드라이브를 지정하세요.' -ForegroundColor Yellow
        }
    }
}
catch {
    Write-Host '참고: 디스크 여유 공간을 확인하지 못했습니다.'
}

if ($DryRun) {
    foreach ($it in $items) {
        Write-Host ''
        Write-Host ('[DryRun] 받을 파일: {0} ({1:N2} GB)' -f $it.Name, ($it.Size / $GB))
        Write-Host ('  주소: ' + $it.Url)
        Write-Host ('  저장: ' + $it.Path)
        Write-Host ('  SHA256: ' + $it.Sha)
    }
    if (-not $SkipLlama) {
        Write-Host ''
        Write-Host ('[DryRun] 압축 풀 위치: ' + $LlamaDir)
    }
}
else {
    function Save-Verified($Item) {
        $final = $Item.Path
        $part = $final + '.part'
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $final) | Out-Null

        if (Test-Path -LiteralPath $final) {
            if ((Get-Item -LiteralPath $final).Length -eq $Item.Size) {
                Write-Host ('기존 파일 확인 중: ' + $Item.Name)
                $h = (Get-FileHash -LiteralPath $final -Algorithm SHA256).Hash
                if ($h -eq $Item.Sha) {
                    Write-Host '  이미 받아져 있고 해시가 일치합니다. 건너뜁니다.'
                    return
                }
            }
            Write-Host '  기존 파일이 올바르지 않아 지우고 다시 받습니다.'
            Remove-Item -LiteralPath $final -Force
        }

        $partComplete = (Test-Path -LiteralPath $part) -and ((Get-Item -LiteralPath $part).Length -eq $Item.Size)
        if (-not $partComplete) {
            Write-Host ('내려받는 중: {0} ({1:N2} GB)' -f $Item.Name, ($Item.Size / $GB))
            $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
            if ($curl) {
                & curl.exe -L --fail --retry 5 -C - -o $part $Item.Url
                if ($LASTEXITCODE -ne 0) {
                    Stop-Script ('다운로드에 실패했습니다 (curl 종료 코드 {0}). 다시 실행하면 이어받습니다.' -f $LASTEXITCODE)
                }
            }
            else {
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

        Write-Host ('SHA256 확인 중: ' + $Item.Name)
        $hash = (Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash
        if ($hash -ne $Item.Sha) {
            Remove-Item -LiteralPath $part -Force
            Stop-Script ('{0} 의 SHA256 이 일치하지 않아 파일을 지웠습니다. 다시 실행해 주세요. (기대값 {1}, 실제값 {2})' -f $Item.Name, $Item.Sha, $hash)
        }
        Move-Item -LiteralPath $part -Destination $final -Force
        Write-Host '  확인 완료.'
    }

    foreach ($it in $items) { Save-Verified $it }

    if (-not $SkipLlama) {
        New-Item -ItemType Directory -Force -Path $LlamaDir | Out-Null
        foreach ($it in ($items | Where-Object { $_.Kind -eq 'llama' })) {
            Write-Host ('압축 해제 중: ' + $it.Name)
            Expand-Archive -LiteralPath $it.Path -DestinationPath $LlamaDir -Force
        }
        Write-Host ('llama.cpp 설치 위치: ' + $LlamaDir)
    }
}

Write-Host ''
Write-Host '=== 완료 ===' -ForegroundColor Green
Write-Host '다음 명령으로 서버를 실행하세요:'
foreach ($k in $modelKeys) {
    Write-Host ('  .\run.ps1 -Model {0} -Context 128k' -f $k)
}
