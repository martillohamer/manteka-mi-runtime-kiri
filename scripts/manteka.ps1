param(
    [Parameter(Position = 0)]
    [string]$Command = "help",
    [Parameter(Position = 1)]
    [string]$Arg = "",
    [Parameter(Position = 2)]
    [string]$Arg2 = ""
)

$RepoRoot   = "C:\Users\astur\Desktop\mi-runtime"
$ExeRelease = Join-Path $RepoRoot "target\release\kiri-win.exe"
$EsJson     = Join-Path $RepoRoot "crates\kiri\src\ui\lang\es.json"
$PipePath   = "\\.\pipe\kiri"

$Profiles = @{
    "ia"      = @("ollama", "LibreChat", "rag_api", "vectordb", "chat-mongodb", "chat-meilisearch", "memory-service", "librechat-admin-panel", "freellmapi-main-freellmapi-1")
    "searvga" = @("searvga_core", "searvga_inspector", "searvga_tor", "searxng")
    "immich"  = @("immich_postgres", "immich_redis", "immich_machine_learning")
    "opengym" = @("opengym-web-1", "opengym-api-1")
}

function Write-Banner {
    Write-Host ""
    Write-Host "  +=========================================================+" -ForegroundColor DarkGreen
    Write-Host "  |  MANTEKA.RUNTIME  //  LATVERIA ENGINEERING  //  DOOM    |" -ForegroundColor Green
    Write-Host "  |  DOOMSDAY CLI  #00E676  |  Windows + WSL2               |" -ForegroundColor Green
    Write-Host "  +=========================================================+" -ForegroundColor DarkGreen
    Write-Host ""
}

function Show-Status {
    Write-Banner
    $proc = Get-Process -Name "kiri-win" -ErrorAction SilentlyContinue
    $pipeOk = Test-Path $PipePath
    $ctx = "desconocido"
    try { $ctx = (docker context show 2>$null).Trim() } catch { $ctx = "desconocido" }

    Write-Host "  [UI]      kiri-win.exe : " -NoNewline
    if ($proc) { Write-Host "EN MARCHA (PID $($proc.Id))" -ForegroundColor Green } else { Write-Host "DETENIDO" -ForegroundColor Yellow }

    Write-Host "  [PIPE]    \\.\pipe\kiri: " -NoNewline
    if ($pipeOk) { Write-Host "ACTIVA" -ForegroundColor Green } else { Write-Host "INACTIVA" -ForegroundColor Red }

    Write-Host "  [DOCKER]  contexto     : " -NoNewline
    if ($ctx -eq "kiri") { Write-Host "$ctx (Doomsday activo)" -ForegroundColor Green } else { Write-Host "$ctx" -ForegroundColor Yellow }

    Write-Host ""
    Write-Host "  Contenedores activos:" -ForegroundColor Green
    try {
        $psOut = docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" 2>$null
        if ($psOut) { $psOut | ForEach-Object { Write-Host "    $_" } }
        else { Write-Host "    (ningun contenedor en ejecucion)" -ForegroundColor DarkGray }
    } catch {
        Write-Host "    No se pudo consultar docker ps." -ForegroundColor Red
    }
    Write-Host ""
}

function Show-Doctor {
    Write-Banner
    Write-Host "  Ejecutando diagnostico Doomsday..." -ForegroundColor Green
    Write-Host ""

    if (Test-Path $ExeRelease) {
        $sizeMB = [math]::Round((Get-Item $ExeRelease).Length / 1MB, 1)
        Write-Host "  [OK] Binario --release presente ($sizeMB MB)" -ForegroundColor Green
    } else {
        Write-Host "  [!!] No se encuentra target\release\kiri-win.exe" -ForegroundColor Red
    }

    if (Test-Path $PipePath) {
        Write-Host "  [OK] Named pipe \\.\pipe\kiri accesible" -ForegroundColor Green
    } else {
        Write-Host "  [!!] Named pipe \\.\pipe\kiri inactiva (arranca MANTEKA.RUNTIME)" -ForegroundColor Yellow
    }

    if (Test-Path $EsJson) {
        $bytes = [System.IO.File]::ReadAllBytes($EsJson)
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            Write-Host "  [!!] es.json tiene UTF-8 BOM (puede romper la carga de espanol)" -ForegroundColor Red
        } else {
            Write-Host "  [OK] es.json limpio (UTF-8 sin BOM)" -ForegroundColor Green
        }
    }

    try {
        $ctx = (docker context show 2>$null).Trim()
        Write-Host "  [INFO] Contexto Docker actual: $ctx" -ForegroundColor Cyan
    } catch {
        Write-Host "  [!!] CLI de docker no disponible en PATH" -ForegroundColor Red
    }

    try {
        $wslCount = (wsl -l -v 2>$null | Select-String "Running").Count
        Write-Host "  [INFO] Distros WSL2 en ejecucion: $wslCount" -ForegroundColor Cyan
    } catch {
        Write-Host "  [!!] No se pudo consultar WSL2" -ForegroundColor Yellow
    }
    Write-Host ""
}

function Show-Profiles {
    Write-Banner
    Write-Host "  Perfiles disponibles:" -ForegroundColor Green
    Write-Host ""
    foreach ($k in ($Profiles.Keys | Sort-Object)) {
        $count = $Profiles[$k].Count
        Write-Host ("    {0,-10} ({1} contenedores)" -f $k, $count) -ForegroundColor Cyan
    }
    Write-Host ""
    Write-Host "  Uso: manteka up <perfil> | manteka down <perfil>" -ForegroundColor DarkGreen
    Write-Host ""
}

function Invoke-ProfileAction {
    param([string]$Action, [string]$Name)
    if (-not $Name -or -not $Profiles.ContainsKey($Name.ToLower())) {
        Write-Host "  Perfil invalido. Usa: manteka profiles" -ForegroundColor Yellow
        return
    }
    $targets = $Profiles[$Name.ToLower()]
    Write-Banner
    if ($Action -eq "up") {
        Write-Host "  Encendiendo perfil '$Name'..." -ForegroundColor Green
        foreach ($t in $targets) {
            docker start $t 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { Write-Host "    [UP]   $t" -ForegroundColor Green }
            else { Write-Host "    [SKIP] $t" -ForegroundColor DarkGray }
        }
    } else {
        Write-Host "  Apagando perfil '$Name'..." -ForegroundColor Yellow
        foreach ($t in $targets) {
            docker stop $t 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) { Write-Host "    [DOWN] $t" -ForegroundColor DarkGreen }
            else { Write-Host "    [SKIP] $t" -ForegroundColor DarkGray }
        }
    }
    Write-Host ""
}

function Invoke-Logs {
    param([string]$Container, [string]$Tail = "80")
    Write-Banner
    if (-not $Container) {
        Write-Host "  Uso: manteka logs <contenedor> [lineas]" -ForegroundColor Yellow
        Write-Host ""
        return
    }
    $n = 80
    if ($Tail -match '^\d+$') { $n = [int]$Tail }
    Write-Host "  Logs de '$Container' (ultimas $n lineas)..." -ForegroundColor Green
    docker logs --tail $n $Container
    Write-Host ""
}

function Invoke-Restore {
    param([string]$ZipArg)
    Write-Banner
    $snapRoot = Join-Path $RepoRoot "snapshots"
    if (-not $ZipArg) {
        if (-not (Test-Path $snapRoot)) {
            Write-Host "  [!!] No existe la carpeta snapshots/." -ForegroundColor Red
            return
        }
        $latest = Get-ChildItem $snapRoot -Filter "*.zip" | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if (-not $latest) {
            Write-Host "  [!!] No hay snapshots .zip disponibles." -ForegroundColor Red
            return
        }
        $ZipArg = $latest.FullName
    } elseif (-not (Test-Path $ZipArg)) {
        $candidate = Join-Path $snapRoot $ZipArg
        if (Test-Path $candidate) { $ZipArg = $candidate }
        else {
            Write-Host "  [!!] No se encuentra el zip: $ZipArg" -ForegroundColor Red
            return
        }
    }

    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $stage = Join-Path $env:TEMP "manteka-restore-$stamp"
    Expand-Archive -Path $ZipArg -DestinationPath $stage -Force

    $stateFile = Join-Path $stage "state.json"
    if (Test-Path $stateFile) {
        $st = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        Write-Host "  Snapshot   : $ZipArg" -ForegroundColor Cyan
        Write-Host "  Creado     : $($st.created_at)" -ForegroundColor Cyan
        Write-Host "  Contexto   : $($st.docker_context)" -ForegroundColor Cyan
        Write-Host "  BOM es.json: $($st.es_json_has_bom)" -ForegroundColor Cyan
    }

    $dstRestore = Join-Path $snapRoot "_restored\$stamp"
    New-Item -ItemType Directory -Path $dstRestore -Force | Out-Null
    Copy-Item (Join-Path $stage "*") -Destination $dstRestore -Recurse -Force

    $ans = Read-Host "  Sobrescribir docs/scripts/es.json en el repo desde este snapshot? (s/N)"
    if ($ans.ToLower() -eq "s") {
        foreach ($rel in @("README.md","HANDOFF.md","ARCHITECTURE.md","CHANGELOG.md","scripts\manteka.ps1","scripts\latveria-hud.ps1","crates\kiri\src\ui\lang\es.json")) {
            $src = Join-Path $stage $rel
            if (Test-Path $src) {
                Copy-Item $src (Join-Path $RepoRoot $rel) -Force
                Write-Host "    [RESTORED] $rel" -ForegroundColor Green
            }
        }
    } else {
        Write-Host "  Extraccion segura guardada en: $dstRestore" -ForegroundColor DarkGreen
    }
    Remove-Item $stage -Recurse -Force
    Write-Host ""
}

function Invoke-Prune {
    param([string]$Flag)
    Write-Banner
    Write-Host "  Buscando imagenes huerfanas (dangling)..." -ForegroundColor Green
    $dangling = @()
    try {
        $dangling = @(docker images -f "dangling=true" -q 2>$null)
    } catch {
        Write-Host "  [!!] No se pudo consultar docker images." -ForegroundColor Red
        return
    }

    if ($dangling.Count -eq 0) {
        Write-Host "  [OK] Sin imagenes huerfanas que limpiar." -ForegroundColor Green
        Write-Host ""
        return
    }

    Write-Host "  Encontradas $($dangling.Count) imagen(es) huerfana(s)." -ForegroundColor Yellow
    if ($Flag -ne "--force" -and $Flag -ne "-f") {
        $ans = Read-Host "  Confirmar eliminacion con 'docker image prune -f'? (s/N)"
        if ($ans.ToLower() -ne "s") {
            Write-Host "  Cancelado." -ForegroundColor DarkGray
            Write-Host ""
            return
        }
    }
    docker image prune -f
    Write-Host ""
}

function Invoke-Snapshot {
    Write-Banner
    $snapRoot = Join-Path $RepoRoot "snapshots"
    New-Item -ItemType Directory -Path $snapRoot -Force | Out-Null

    $stamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $stage = Join-Path $env:TEMP "manteka-snap-$stamp"
    New-Item -ItemType Directory -Path $stage -Force | Out-Null

    $filesToCopy = @(
        "README.md",
        "HANDOFF.md",
        "ARCHITECTURE.md",
        "CHANGELOG.md",
        "scripts\manteka.ps1",
        "scripts\latveria-hud.ps1",
        "crates\kiri\src\ui\lang\es.json"
    )

    foreach ($rel in $filesToCopy) {
        $src = Join-Path $RepoRoot $rel
        if (Test-Path $src) {
            $dst = Join-Path $stage $rel
            New-Item -ItemType Directory -Path (Split-Path $dst) -Force | Out-Null
            Copy-Item $src $dst -Force
        }
    }

    $ctx = "desconocido"
    try { $ctx = (docker context show 2>$null).Trim() } catch {}
    $psNames = @()
    try { $psNames = @(docker ps -a --format "{{.Names}}" 2>$null) } catch {}

    $esBom = $false
    if (Test-Path $EsJson) {
        $b = [System.IO.File]::ReadAllBytes($EsJson)
        $esBom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    }

    $stateObj = [ordered]@{
        created_at       = (Get-Date -Format "o")
        repo_root        = $RepoRoot
        docker_context   = $ctx
        es_json_has_bom  = $esBom
        profiles         = $Profiles
        containers_all   = $psNames
    }
    $stateJson = $stateObj | ConvertTo-Json -Depth 5
    [System.IO.File]::WriteAllText((Join-Path $stage "state.json"), $stateJson, (New-Object System.Text.UTF8Encoding($false)))

    $zipPath = Join-Path $snapRoot "manteka-snapshot-$stamp.zip"
    Compress-Archive -Path (Join-Path $stage "*") -DestinationPath $zipPath -Force
    Remove-Item $stage -Recurse -Force

    $kb = [math]::Round((Get-Item $zipPath).Length / 1KB, 1)
    Write-Host "  [OK] Snapshot exportado: $zipPath ($kb KB)" -ForegroundColor Green
    Write-Host ""
}

switch ($Command.ToLower()) {
    "status"   { Show-Status }
    "doctor"   { Show-Doctor }
    "profiles" { Show-Profiles }
    "up"       { Invoke-ProfileAction -Action "up" -Name $Arg }
    "down"     { Invoke-ProfileAction -Action "down" -Name $Arg }
    "logs"     { Invoke-Logs -Container $Arg -Tail $Arg2 }
    "restore"  { Invoke-Restore -ZipArg $Arg }
    "prune"    { Invoke-Prune -Flag $Arg }
    "snapshot" { Invoke-Snapshot }
    "launch"   {
        if (Test-Path $ExeRelease) {
            Write-Host "  Lanzando MANTEKA.RUNTIME (--release)..." -ForegroundColor Green
            Start-Process $ExeRelease
        } else {
            Write-Host "  No existe $ExeRelease. Ejecuta: cargo build -p kiri-win --release" -ForegroundColor Red
        }
    }
    default {
        Write-Banner
        Write-Host "  Uso: manteka <comando>" -ForegroundColor Green
        Write-Host ""
        Write-Host "    status      Estado de la UI, named pipe, contexto Docker y contenedores"
        Write-Host "    doctor      Diagnostico de salud (release, pipe, es.json sin BOM, WSL2)"
        Write-Host "    profiles    Lista los perfiles de contenedores disponibles"
        Write-Host "    up <p>      Arranca todos los contenedores de un perfil"
        Write-Host "    down <p>    Detiene todos los contenedores de un perfil"
        Write-Host "    logs <c>    Muestra ultimas lineas de logs de un contenedor"
        Write-Host "    restore [z] Inspecciona y restaura un snapshot .zip (o el ultimo)"
        Write-Host "    prune       Limpia imagenes huerfanas (usa 'manteka prune -f' sin prompt)"
        Write-Host "    snapshot    Exporta un .zip portable con docs, scripts, es.json y state.json"
        Write-Host "    launch      Arranca kiri-win.exe (--release) desde cualquier carpeta"
        Write-Host "    help        Muestra esta ayuda"
        Write-Host ""
    }
}