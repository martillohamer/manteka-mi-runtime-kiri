# ARCHITECTURE.md - MANTEKA.RUNTIME

- crates/kiri-win/: Host Windows (WebView2, named pipe \\.\pipe\kiri).
- crates/kiri/src/ui/index.html: Interfaz principal (CSS + JS).
- crates/kiri/src/ui/lang/: Diccionarios JSON en UTF-8 sin BOM.
- crates/kiri/src/ui/lang.rs: Registro estatico y envio dinamico al WebView2.
- crates/kiri/src/ui/langstep.js: Tabla de idiomas y alias (Castellano -> es).
