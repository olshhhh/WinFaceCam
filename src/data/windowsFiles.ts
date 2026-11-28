import bootstrapPs1 from '../../bootstrap.ps1?raw';
import faceCamPs1 from '../../FaceCam.ps1?raw';
import runspacePsm1 from '../../Core/RunspaceManager.psm1?raw';
import diagnosticsPsm1 from '../../Core/Diagnostics.psm1?raw';
import webcamEnginePsm1 from '../../Core/WebcamEngine.psm1?raw';
import filterEnginePsm1 from '../../Core/FilterEngine.psm1?raw';
import mainWindowXaml from '../../UI/MainWindow.xaml?raw';
import overlayWindowXaml from '../../UI/OverlayWindow.xaml?raw';
import guiControllerPsm1 from '../../UI/GuiController.psm1?raw';
import cliControllerPsm1 from '../../UI/CliController.psm1?raw';
import filtersJson from '../../Data/filters.json?raw';
import verifyPs1 from '../../Tests/Verify-FaceCam.ps1?raw';
import readmeMd from '../../README.md?raw';

export interface WindowsSourceFile {
  path: string;
  role: string;
  content: string;
}

export const WINDOWS_SOURCE_FILES: WindowsSourceFile[] = [
  { path: 'bootstrap.ps1', role: 'Lanzador Zero-Install desde GitHub (TLS 1.2, STA, limpieza temporal)', content: bootstrapPs1 },
  { path: 'FaceCam.ps1', role: 'Orquestador principal GUI STA / CLI', content: faceCamPs1 },
  { path: 'Core/WebcamEngine.psm1', role: 'Captura DirectShow COM sin DLLs externas + simulador virtual', content: webcamEnginePsm1 },
  { path: 'Core/FilterEngine.psm1', role: 'Motor de filtros de píxeles en tiempo real (C# en memoria)', content: filterEnginePsm1 },
  { path: 'Core/RunspaceManager.psm1', role: 'RunspacePool seguro y cola ConcurrentQueue para WPF', content: runspacePsm1 },
  { path: 'Core/Diagnostics.psm1', role: 'Auditoría CIM de Windows 10/11 y cámaras PnP', content: diagnosticsPsm1 },
  { path: 'UI/OverlayWindow.xaml', role: 'Ventana flotante sin bordes y arrastrable (Topmost)', content: overlayWindowXaml },
  { path: 'UI/MainWindow.xaml', role: 'Ventana principal redimensionable de FaceCam', content: mainWindowXaml },
  { path: 'UI/GuiController.psm1', role: 'Controlador WPF con WriteableBitmap y accesorios', content: guiControllerPsm1 },
  { path: 'UI/CliController.psm1', role: 'Modo diagnóstico en consola', content: cliControllerPsm1 },
  { path: 'Data/filters.json', role: 'Catálogo de filtros, accesorios y formas', content: filtersJson },
  { path: 'Tests/Verify-FaceCam.ps1', role: 'Suite de verificación AST, JSON, XAML y manifiesto', content: verifyPs1 },
  { path: 'README.md', role: 'Documentación, privilegios y uso en una línea', content: readmeMd },
];
