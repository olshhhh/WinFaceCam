/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

import React, { useCallback, useEffect, useRef, useState } from 'react';
import { DesktopWorkspace } from './components/DesktopWorkspace';
import { ControlSidebar } from './components/ControlSidebar';
import type { SnapshotItem } from './components/ControlSidebar';
import { WindowsPackageView } from './components/WindowsPackageView';
import { DEFAULT_SETTINGS, FILTERS } from './utils/camConfig';
import type { WindowSettings } from './utils/camConfig';

type ActiveTab = 'studio' | 'windows';

export default function App() {
  const [activeTab, setActiveTab] = useState<ActiveTab>('studio');
  const [settings, setSettings] = useState<WindowSettings>(DEFAULT_SETTINGS);
  const [useRealCamera, setUseRealCamera] = useState<boolean>(false);
  const [cameraError, setCameraError] = useState<string | null>(null);
  const [snapshots, setSnapshots] = useState<SnapshotItem[]>([]);

  const videoRef = useRef<HTMLVideoElement | null>(null);
  const streamRef = useRef<MediaStream | null>(null);

  const stopStream = useCallback(() => {
    if (streamRef.current) {
      streamRef.current.getTracks().forEach((track) => track.stop());
      streamRef.current = null;
    }
    if (videoRef.current) {
      videoRef.current.srcObject = null;
    }
  }, []);

  const startRealCamera = useCallback(async () => {
    setCameraError(null);
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) {
      setCameraError('Tu navegador no permite acceso directo a cámara en este entorno. Usa el simulador o ejecuta la app nativa de Windows.');
      setUseRealCamera(false);
      return;
    }

    try {
      stopStream();
      const stream = await navigator.mediaDevices.getUserMedia({
        video: { facingMode: 'user', width: { ideal: 1280 }, height: { ideal: 720 } },
        audio: false,
      });
      streamRef.current = stream;
      if (videoRef.current) {
        videoRef.current.srcObject = stream;
        await videoRef.current.play();
      }
      setUseRealCamera(true);
    } catch {
      setCameraError('No se detectó una cámara disponible o el permiso fue denegado. Manteniendo el simulador activo.');
      setUseRealCamera(false);
    }
  }, [stopStream]);

  const handleToggleCameraMode = useCallback(() => {
    if (useRealCamera) {
      stopStream();
      setUseRealCamera(false);
      setCameraError(null);
    } else {
      void startRealCamera();
    }
  }, [useRealCamera, startRealCamera, stopStream]);

  useEffect(() => {
    return () => {
      stopStream();
    };
  }, [stopStream]);

  const handleUpdateSettings = useCallback((partial: Partial<WindowSettings>) => {
    setSettings((prev) => ({ ...prev, ...partial }));
  }, []);

  const handleTakeSnapshot = useCallback(
    (dataUrl: string) => {
      const filterObj = FILTERS.find((f) => f.id === settings.filter);
      const id = String(Date.now()).slice(-6);
      setSnapshots((prev) => [
        {
          id,
          dataUrl,
          filterLabel: filterObj ? filterObj.label : settings.filter,
          createdAt: new Date().toLocaleTimeString('es-ES'),
        },
        ...prev.slice(0, 5),
      ]);
    },
    [settings.filter]
  );

  const handleDeleteSnapshot = useCallback((id: string) => {
    setSnapshots((prev) => prev.filter((item) => item.id !== id));
  }, []);

  return (
    <div className="min-h-screen bg-slate-50 text-slate-900 flex flex-col">
      {/* Barra superior: 3 zonas exactas */}
      <header className="bg-white border-b border-slate-200 px-4 sm:px-6 py-3 flex items-center justify-between gap-3 sm:gap-8">
        <a
          href="#top"
          onClick={(e) => {
            e.preventDefault();
            setActiveTab('studio');
          }}
          className="text-base sm:text-lg font-bold tracking-tight text-slate-900 font-display whitespace-nowrap shrink-0"
        >
          FaceCam Studio
        </a>

        <nav aria-label="Navegación principal" className="flex items-center gap-4 sm:gap-6 text-xs sm:text-sm font-medium">
          <button
            type="button"
            onClick={() => setActiveTab('studio')}
            aria-current={activeTab === 'studio' ? 'page' : undefined}
            className={`py-1 border-b-2 transition-colors whitespace-nowrap shrink-0 ${
              activeTab === 'studio'
                ? 'border-blue-600 text-slate-900'
                : 'border-transparent text-slate-500 hover:text-slate-900'
            }`}
          >
            Estudio
          </button>
          <button
            type="button"
            onClick={() => setActiveTab('windows')}
            aria-current={activeTab === 'windows' ? 'page' : undefined}
            className={`py-1 border-b-2 transition-colors whitespace-nowrap shrink-0 ${
              activeTab === 'windows'
                ? 'border-blue-600 text-slate-900'
                : 'border-transparent text-slate-500 hover:text-slate-900'
            }`}
          >
            Windows (.ps1)
          </button>
        </nav>

        <div className="shrink-0">
          <button
            type="button"
            onClick={handleToggleCameraMode}
            className="px-3 sm:px-4 py-2 text-xs font-semibold text-white bg-blue-600 rounded-lg hover:bg-blue-700 transition-colors whitespace-nowrap shrink-0"
          >
            <span className="sm:hidden">{useRealCamera ? 'Detener' : 'Cámara'}</span>
            <span className="hidden sm:inline">{useRealCamera ? 'Detener Cámara' : 'Activar Cámara Web'}</span>
          </button>
        </div>
      </header>

      <main className="flex-1 max-w-[1440px] w-full mx-auto px-6 py-5 flex flex-col">
        {activeTab === 'studio' ? (
          <div className="flex-1 flex flex-col lg:flex-row gap-5 items-stretch">
            <div className="flex-1 min-w-0 flex flex-col">
              <DesktopWorkspace
                settings={settings}
                useRealCamera={useRealCamera}
                videoRef={videoRef}
                cameraError={cameraError}
                onUpdateSettings={handleUpdateSettings}
                onTakeSnapshot={handleTakeSnapshot}
                onToggleCameraMode={handleToggleCameraMode}
              />
            </div>
            <ControlSidebar
              settings={settings}
              useRealCamera={useRealCamera}
              snapshots={snapshots}
              onUpdateSettings={handleUpdateSettings}
              onToggleCameraMode={handleToggleCameraMode}
              onDeleteSnapshot={handleDeleteSnapshot}
            />
          </div>
        ) : (
          <WindowsPackageView />
        )}
      </main>

      <video ref={videoRef} muted playsInline className="hidden" />
    </div>
  );
}
