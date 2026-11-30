param(
    [Parameter(Mandatory = $true)]
    [string]$EnvId,
    [string]$Service = "cadenza"
)

$ErrorActionPreference = "Stop"

if ($EnvId -notmatch '^[A-Za-z0-9-]+$') {
    throw "环境 ID 只应包含字母、数字和连字符"
}
if ($Service -notmatch '^[A-Za-z0-9-]+$') {
    throw "服务名只应包含字母、数字和连字符"
}

$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$envFile = Join-Path $root ".env.cloudbase.json"
if (-not (Test-Path -LiteralPath $envFile)) {
    throw "缺少 .env.cloudbase.json"
}

$cfg = Get-Content -Raw -LiteralPath $envFile | ConvertFrom-Json
$required = @(
    "CADENZA_ENV",
    "CADENZA_WEB_PASSWORD",
    "CADENZA_COS_SECRET_ID",
    "CADENZA_COS_SECRET_KEY",
    "CADENZA_COS_BUCKET",
    "CADENZA_COS_REGION",
    "CADENZA_COS_DOMAIN",
    "CADENZA_BLOG_URL",
    "CADENZA_BLOG_URL_PROD",
    "CADENZA_BLOG_TOKEN",
    "CADENZA_COOKIE_SECURE"
)
foreach ($key in $required) {
    $value = [string]$cfg.$key
    if ([string]::IsNullOrWhiteSpace($value)) {
        throw "$key 为空，先补在 .env.cloudbase.json"
    }
}
if ($cfg.CADENZA_ENV -ne "production") {
    throw "CADENZA_ENV 需要是 production"
}
if ($cfg.CADENZA_COOKIE_SECURE -ne "true") {
    throw "线上 CADENZA_COOKIE_SECURE 需要是 true"
}
foreach ($key in @("CADENZA_BLOG_URL", "CADENZA_BLOG_URL_PROD")) {
    $value = [string]$cfg.$key
    if ($value -like "*127.0.0.1*" -or $value -notlike "https://crossroads.net.cn*") {
        throw "$key 需要是 https://crossroads.net.cn"
    }
}

$npmRoot = (& npm prefix -g).Trim()
$tcbJs = Join-Path $npmRoot "node_modules\@cloudbase\cli\bin\tcb"
$node = (Get-Command node -ErrorAction Stop).Source
if (-not (Test-Path -LiteralPath $tcbJs)) {
    throw "未找到 CloudBase CLI，先执行 npm install -g @cloudbase/cli"
}

$stage = Join-Path ([System.IO.Path]::GetTempPath()) ("cadenza-cloudrun-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $stage | Out-Null
try {
    $excludeDirs = @(
        (Join-Path $root "web\node_modules"),
        (Join-Path $root "web\dist"),
        (Join-Path $root ".git"),
        (Join-Path $root ".cursor"),
        (Join-Path $root ".workbuddy"),
        (Join-Path $root "design")
    )
    & robocopy $root $stage /E /NFL /NDL /NJH /NJS /XD @excludeDirs /XF .env .env.cloudbase.json | Out-Null
    if ($LASTEXITCODE -ge 8) {
        throw "整理部署目录失败（robocopy $LASTEXITCODE）"
    }

    $json = $cfg | ConvertTo-Json -Compress -Depth 5
    $escaped = $json.Replace('\', '\\').Replace('"', '\"')
    $arguments = "`"$tcbJs`" cloudrun deploy --env-id $EnvId --service-name $Service --source `"$stage`" --port 8080 --min-num 1 --max-num 2 --env-params `"$escaped`" --force --wait"
    Write-Host "部署到环境 $EnvId，服务 $Service，端口 8080"

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $node
    $psi.Arguments = $arguments
    $psi.WorkingDirectory = $root
    $psi.UseShellExecute = $false
    $process = [System.Diagnostics.Process]::Start($psi)
    $process.WaitForExit()
    if ($process.ExitCode -ne 0) {
        exit $process.ExitCode
    }
}
finally {
    if (Test-Path -LiteralPath $stage) {
        Remove-Item -LiteralPath $stage -Recurse -Force
    }
}
