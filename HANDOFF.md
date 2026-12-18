# HANDOFF.md - MANTEKA.RUNTIME

## Estado actual (Diciembre 2026)
- Tema Doomsday aplicado: fondo #050806, Doom Green #00E676, bordes Latveria Steel.
- Hex azules eliminados en index.html (CSS, ACCENTS, HT_DECO) y setup.html.
- UTF-8 BOM eliminado de crates/kiri/src/ui/lang/es.json; idioma Espanol operativo.
- Binarios compilados y WSL2 Ubuntu 26.04 activo (~35 MB / 10 GB RAM, 4 CPUs, named pipe \\.\pipe\kiri).

## Compilacion rapida
Stop-Process -Name kiri-win -Force -ErrorAction SilentlyContinue
cargo build -p kiri-win
.\target\debug\kiri-win.exe
