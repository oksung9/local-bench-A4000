# Inkling 2 Mini UD-IQ1_M (RTX A4000) run: starts llama.cpp llama-server with the exact settings used for the measurements.
# Inkling 2 Mini UD-IQ1_M (RTX A4000) 실행: 측정에 쓴 설정 그대로 llama.cpp llama-server 를 띄웁니다.
# https://local-bench.xyz
# MIT License
[CmdletBinding()]
param(
    [ValidateSet('32k', '56k', '128k', '256k', '384k')]
    [string]$Context = '128k',
    [int]$Port = 8080,
    [string]$HostAddr = '127.0.0.1',
    [int]$Threads = 8,
    [int]$CpuMoe = -1,
    [string]$Effort = 'max',
    [string]$ServerExe = '',
    [string]$ModelPath = '',
    [string[]]$Extra = @(),
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

function Stop-Script([string]$Message) {
    Write-Host ('Error / 오류: ' + $Message) -ForegroundColor Red
    exit 1
}

# Windows CommandLineToArgvW 규칙에 맞게 인자 하나를 따옴표 처리합니다.
function ConvertTo-WinArg([string]$Arg) {
    if ($Arg.Length -gt 0 -and $Arg -notmatch '[\s"]') { return $Arg }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.Append([char]34)
    $bs = 0
    foreach ($ch in $Arg.ToCharArray()) {
        if ($ch -eq [char]92) {
            $bs++
        }
        elseif ($ch -eq [char]34) {
            [void]$sb.Append([char]92, ($bs * 2 + 1))
            [void]$sb.Append([char]34)
            $bs = 0
        }
        else {
            if ($bs -gt 0) { [void]$sb.Append([char]92, $bs); $bs = 0 }
            [void]$sb.Append($ch)
        }
    }
    if ($bs -gt 0) { [void]$sb.Append([char]92, ($bs * 2)) }
    [void]$sb.Append([char]34)
    return $sb.ToString()
}

$Root = $PSScriptRoot
if ([string]::IsNullOrEmpty($Root)) { $Root = (Get-Location).Path }

$Model = 'iq1m'
$modelFileName = 'Inkling-2-Mini-UD-IQ1_M.gguf'

# 컨텍스트 프로필: ctx, KV 캐시 양자화 여부, ubatch, n-cpu-moe
$profiles = @{
    '32k'  = @{ Ctx = 36864;  Q8 = $false; Ub = 512; Moe = 0 }
    '56k'  = @{ Ctx = 61440;  Q8 = $true;  Ub = 512; Moe = 0 }
    '128k' = @{ Ctx = 135168; Q8 = $true;  Ub = 256; Moe = 0 }
    '256k' = @{ Ctx = 266240; Q8 = $true;  Ub = 128; Moe = 0 }
    '384k' = @{ Ctx = 397312; Q8 = $true;  Ub = 128; Moe = 24 }
}
$p = $profiles[$Context]

# 실행 파일과 모델 위치 찾기
$exe = $ServerExe
if ([string]::IsNullOrEmpty($exe)) {
    $llamaRoot = Join-Path (Join-Path $Root 'llama.cpp') 'b12810'
    if (Test-Path -LiteralPath $llamaRoot) {
        $found = Get-ChildItem -LiteralPath $llamaRoot -Recurse -Filter 'llama-server.exe' -File -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($found) { $exe = $found.FullName }
    }
    if ([string]::IsNullOrEmpty($exe)) {
        if ($DryRun) {
            Write-Host 'llama-server.exe not found (continuing because of DryRun). Run install.ps1 first.' -ForegroundColor Yellow
            Write-Host 'llama-server.exe 를 찾지 못했습니다 (DryRun 이라 계속 진행합니다). install.ps1 을 먼저 실행하세요.' -ForegroundColor Yellow
            $exe = Join-Path $llamaRoot 'llama-server.exe'
        }
        else {
            Stop-Script "llama-server.exe not found. Please run install.bat (or .\install.ps1) first.`nllama-server.exe 를 찾지 못했습니다. 먼저 install.bat (또는 .\install.ps1) 을 실행해 주세요."
        }
    }
}
elseif (-not (Test-Path -LiteralPath $exe) -and -not $DryRun) {
    Stop-Script ('The specified -ServerExe file does not exist / 지정한 -ServerExe 파일이 없습니다: ' + $exe)
}

$mp = $ModelPath
if ([string]::IsNullOrEmpty($mp)) {
    $mp = Join-Path (Join-Path $Root 'models') $modelFileName
}
if (-not (Test-Path -LiteralPath $mp)) {
    if ($DryRun) {
        Write-Host ('Model file not found yet (continuing because of DryRun): ' + $mp) -ForegroundColor Yellow
        Write-Host ('모델 파일이 아직 없습니다 (DryRun 이라 계속 진행합니다): ' + $mp) -ForegroundColor Yellow
    }
    else {
        Stop-Script ('Model file not found: ' + $mp + ' Please run install.bat (or .\install.ps1) first.' + "`n" + '모델 파일을 찾지 못했습니다: ' + $mp + ' 먼저 install.bat (또는 .\install.ps1) 을 실행해 주세요.')
    }
}

# 인자 목록 (순서 고정)
$moe = $p.Moe
if ($CpuMoe -ge 0) { $moe = $CpuMoe }

$a = New-Object System.Collections.Generic.List[string]
$a.AddRange([string[]]@('-m', $mp, '--alias', ('inkling-2-mini-' + $Model)))
$a.AddRange([string[]]@('-c', [string]$p.Ctx, '-ngl', '99', '-fa', 'on', '--jinja', '-np', '1'))
$a.AddRange([string[]]@('-t', [string]$Threads, '-ub', [string]$p.Ub))
if ($p.Q8) { $a.AddRange([string[]]@('-ctk', 'q8_0', '-ctv', 'q8_0')) }
if ($moe -gt 0) { $a.AddRange([string[]]@('--n-cpu-moe', [string]$moe)) }
$a.AddRange([string[]]@('--temp', '1.0', '--top-p', '1.0', '--top-k', '0', '--min-p', '0'))
if (-not [string]::IsNullOrEmpty($Effort)) {
    $a.AddRange([string[]]@('--chat-template-kwargs', ('{"reasoning_effort":"' + $Effort + '"}')))
}
$a.AddRange([string[]]@('--host', $HostAddr, '--port', [string]$Port))
if ($Extra -and $Extra.Count -gt 0) { $a.AddRange([string[]]$Extra) }

$quoted = foreach ($x in $a) { ConvertTo-WinArg $x }
$argString = $quoted -join ' '

Write-Host '=== Inkling 2 Mini UD-IQ1_M (A4000) starting server / 서버 실행 ==='
Write-Host ('Model / 모델: {0} ({1})' -f $Model, (Split-Path -Leaf $mp))
Write-Host ('Profile / 프로필: {0} (ctx {1}, ubatch {2}, KV cache / KV 캐시 {3}, n-cpu-moe {4})' -f $Context, $p.Ctx, $p.Ub, $(if ($p.Q8) { 'q8_0' } else { 'f16' }), $moe)
Write-Host ('Web UI URL / 웹 UI 주소: http://{0}:{1}' -f $HostAddr, $Port)
Write-Host ('OpenAI-compatible URL / OpenAI 호환 주소: http://{0}:{1}/v1' -f $HostAddr, $Port)
if ($Context -eq '384k') {
    Write-Host 'Hint: with 384k, part of the model stays in system RAM, so it is slower.'
    Write-Host '힌트: 384k 는 모델 일부가 시스템 RAM 에 남아 있어 느립니다.'
}
Write-Host ''
Write-Host 'Launch command / 실행 명령:'
Write-Host ('"{0}" {1}' -f $exe, $argString)

if ($DryRun) {
    Write-Host ''
    Write-Host '[DryRun] Exiting without launching. / 실행하지 않고 종료합니다.' -ForegroundColor Yellow
    exit 0
}

Write-Host ''
Write-Host 'Starting the server. Press Ctrl+C to stop. / 서버를 시작합니다. 끝내려면 Ctrl+C 를 누르세요.'
$proc = Start-Process -FilePath $exe -ArgumentList $argString -NoNewWindow -Wait -PassThru
exit $proc.ExitCode
