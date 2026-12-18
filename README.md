<div align="center">

<img src="./assets/doomsday-banner.svg" alt="MANTEKA.RUNTIME — Doomsday Edition" width="100%" />

<br/>

![Status](https://img.shields.io/badge/ESTADO-OPERATIVO-00e676?style=for-the-badge&labelColor=050806)
![Theme](https://img.shields.io/badge/TEMA-DOOMSDAY_%2300E676-00c853?style=for-the-badge&labelColor=050806)
![Platform](https://img.shields.io/badge/PLATAFORMA-WINDOWS_%2B_WSL2-1f3329?style=for-the-badge&labelColor=050806&logo=windows&logoColor=00e676)
![Language](https://img.shields.io/badge/IDIOMA-ESPA%C3%91OL_100%25-00a846?style=for-the-badge&labelColor=050806)
![License](https://img.shields.io/badge/LICENCIA-APACHE--2.0-1f3329?style=for-the-badge&labelColor=050806)

**Runtime de contenedores ultraligero basado en Kiri para Windows y WSL2, diseñado bajo la identidad visual *Avengers: Doomsday / Latveria Steel* con consola en Español nativo.**

[Arquitectura](./ARCHITECTURE.md) · [Handoff](./HANDOFF.md) · [Changelog](./CHANGELOG.md) · [Seguridad](./SECURITY.md)

</div>

---

## Características clave

| Módulo | Especificación | Estado |
| :--- | :--- | :---: |
| **Identidad Doomsday** | Fondo obsidiana `#050806`, bordes Latveria Steel y acento **Doom Green** (`#00E676` / `#00C853` / `#00A846` / `#69F0AE`) | Operativo |
| **Consumo en reposo** | VM Linux en WSL2 Ubuntu 26.04 con **~35 MB / 10 GB RAM** y **4 CPUs** | Verificado |
| **Motor & CLI** | Compatible con `docker`, `docker compose` y `docker buildx` vía named pipe `\\.\pipe\kiri` | Operativo |
| **Localización (i18n)** | 41 idiomas incluidos · `es.json` saneado en **UTF-8 sin BOM** (`Sistema (Español)` activo) | Corregido |

---

## Interfaz Doomsday Edition

<div align="center">

<img src="./assets/ui-modal.png" alt="MANTEKA.RUNTIME — Interfaz Doomsday Edition en Español" width="90%" />

<sub>Consola nativa en Español · Identidad visual Obsidiana `#050806` + Latveria Steel + Doom Green `#00E676`</sub>

</div>

---

## Arranque rápido (Windows + PowerShell)

```powershell
# Compilar la interfaz Windows
cargo build -p kiri-win

# Ejecutar MANTEKA.RUNTIME
.\target\debug\kiri-win.exe
```
---

## Herramientas Doomsday (CLI & HUD)

* **CLI manteka (scripts/manteka.ps1):** status, doctor, profiles, up/down, prune, snapshot y launch.
* **Latveria HUD (scripts/latveria-hud.ps1):** widget WPF TopMost (#050806 / #00E676) con Abrir Kiri y Sync.

```powershell
manteka doctor
manteka profiles
manteka snapshot
Start-Process powershell -ArgumentList '-STA -WindowStyle Hidden -ExecutionPolicy Bypass -File .\scripts\latveria-hud.ps1'
```
