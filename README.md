# FaceCam — Ventana Flotante de Camara Web para Windows 10/11

Aplicacion ligera de escritorio para **Windows 10 (Build 19041+)** y **Windows 11 (incluido 24H2+)** disenada para mostrar tu rostro en tiempo real mediante tu camara web, aplicar filtros divertidos y accesorios, y mover libremente una ventana flotante comoda por cualquier parte de la pantalla.

---

## Ejecucion rapida (Zero-Install desde GitHub)

Abre **PowerShell** (no requiere permisos de Administrador) y ejecuta:

```powershell
irm https://raw.githubusercontent.com/<OWNER>/WinFaceCam/main/bootstrap.ps1 | iex
```

Para modo consola (diagnostico / sin interfaz grafica):

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/<OWNER>/WinFaceCam/main/bootstrap.ps1))) -Cli
```

---

## Que hace FaceCam

- **Captura en tiempo real sin binarios externos**: Utiliza APIs nativas de Windows (DirectShow COM via codigo C# compilado en memoria y WPF `WriteableBitmap`) sin archivos `.exe` ni `.dll` de terceros.
- **Ventana Flotante Comoda y Movible**: Activa el *Modo Flotante* para mostrar tu cara en una ventana sin bordes que puedes arrastrar con el raton a cualquier esquina de tu PC, mantener siempre visible (`Topmost`), cambiar de forma (Circulo, Redondeado, Cuadrado, Panoramico 16:9), ajustar tamano y opacidad.
- **Filtros divertidos en tiempo real**: Normal, Comic Pop, Vision Termica, Pixel Art, VHS Retro, Bordes Neon, Cine Noir y Tono Calido.
- **Accesorios superpuestos ajustables**: Gafas Cool, Corona Real, Bigote Retro, Orejas de Gato, Aureola y Marco Streamer, con ajuste vertical para alinearlos comodamente a tu rostro.
- **Modo Espejo y Captura de Fotos**: Invierte horizontalmente la camara y guarda capturas PNG en `Imagenes\FaceCam`.
- **Simulador integrado**: Si no tienes una camara conectada o esta bloqueada por otra app, puedes activar la camara virtual de prueba para probar filtros y posicionamiento.

## Que NO hace FaceCam

- **No requiere ni solicita privilegios de Administrador (UAC)** ni modifica el Registro de Windows, servicios del sistema o politicas de grupo.
- **No graba ni transmite video por internet**: Todo el procesamiento de pixeles ocurre localmente en memoria RAM de tu equipo.
- **No deja instaladores ni archivos residuales**: `bootstrap.ps1` descarga los scripts en una carpeta temporal unica en `%TEMP%` y la elimina automaticamente al cerrar la aplicacion (`finally`).

## Requisitos y privilegios

- Windows 10 (19041+) o Windows 11.
- PowerShell 5.1 (incluido en Windows) o PowerShell 7+.
- Permiso estandar de privacidad de Windows para acceder a la camara (`Configuracion > Privacidad y seguridad > Camara`).
- No requiere cuenta de Administrador.

## Pruebas automatizadas (solo lectura)

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Tests\Verify-FaceCam.ps1
```

## Transparencia

Este proyecto fue disenado y estructurado con asistencia de IA bajo arquitectura modular PowerShell + WPF/XAML sin dependencias externas. Revisa siempre el codigo fuente antes de ejecutarlo en tu equipo.

## Licencia

Distribuido bajo licencia MIT. Consulta el archivo `LICENSE`.
