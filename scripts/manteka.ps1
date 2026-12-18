param(
    [Parameter(Position = 0)]
    [string]$Command = "help",
    [Parameter(Position = 1)]
    [string]$Arg = ""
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

switch ($Command.ToLower()) {
    "status"   { Show-Status }
    "doctor"   { Show-Doctor }
    "profiles" { Show-Profiles }
    "up"       { Invoke-ProfileAction -Action "up" -Name $Arg }
    "down"     { Invoke-ProfileAction -Action "down" -Name $Arg }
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
        Write-Host "    status     Estado de la UI, named pipe, contexto Docker y contenedores"
        Write-Host "    doctor     Diagnostico de salud (release, pipe, es.json sin BOM, WSL2)"
        Write-Host "    profiles   Lista los perfiles de contenedores disponibles"
        Write-Host "    up <p>     Arranca todos los contenedores de un perfil"
        Write-Host "    down <p>   Detiene todos los contenedores de un perfil"
        Write-Host "    launch     Arranca kiri-win.exe (--release) desde cualquier carpeta"
        Write-Host "    help       Muestra esta ayuda"
        Write-Host ""
    }
}