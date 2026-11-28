import React, { useEffect, useRef, useState } from 'react';
import {
  Camera,
  CornerDownLeft,
  CornerDownRight,
  CornerUpLeft,
  CornerUpRight,
  FlipHorizontal2,
  GripHorizontal,
  Maximize2,
  PictureInPicture2,
  Pin,
  PinOff,
} from 'lucide-react';
import type { Bounds, CornerSnap, Position, WindowSettings } from '../utils/camConfig';
import { FILTERS, clampFloatingPosition, getCornerPosition, getShapeDimensions } from '../utils/camConfig';
import { applyPixelFilterToBuffer, drawAccessoryOverlay, drawVirtualSimulatorScene } from '../utils/pixelFilters';

interface DesktopWorkspaceProps {
  settings: WindowSettings;
  useRealCamera: boolean;
  videoRef: React.RefObject<HTMLVideoElement | null>;
  cameraError: string | null;
  onUpdateSettings: (partial: Partial<WindowSettings>) => void;
  onTakeSnapshot: (dataUrl: string) => void;
  onToggleCameraMode: () => void;
}

export const DesktopWorkspace: React.FC<DesktopWorkspaceProps> = ({
  settings,
  useRealCamera,
  videoRef,
  cameraError,
  onUpdateSettings,
  onTakeSnapshot,
  onToggleCameraMode,
}) => {
  const workspaceRef = useRef<HTMLDivElement | null>(null);
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const offscreenCanvasRef = useRef<HTMLCanvasElement | null>(null);
  const pipVideoRef = useRef<HTMLVideoElement | null>(null);

  const [workspaceBounds, setWorkspaceBounds] = useState<Bounds>({ width: 900, height: 580 });
  const [position, setPosition] = useState<Position>({ x: 540, y: 260 });
  const [hasInitializedPos, setHasInitializedPos] = useState(false);
  const [isDragging, setIsDragging] = useState(false);
  const [fps, setFps] = useState<number>(30);
  const [isPipActive, setIsPipActive] = useState(false);
  const [pipNotice, setPipNotice] = useState<string | null>(null);

  const dragStateRef = useRef<{ startX: number; startY: number; origX: number; origY: number } | null>(null);
  const gazeRef = useRef<{ x: number; y: number }>({ x: 0, y: 0 });
  const settingsRef = useRef(settings);
  settingsRef.current = settings;
  const useRealCameraRef = useRef(useRealCamera);
  useRealCameraRef.current = useRealCamera;

  const dims = getShapeDimensions(settings.size, settings.shape);

  // Measure workspace bounds responsively
  useEffect(() => {
    const el = workspaceRef.current;
    if (!el) return;

    const updateSize = () => {
      const rect = el.getBoundingClientRect();
      if (rect.width > 100 && rect.height > 100) {
        const nextBounds = { width: Math.round(rect.width), height: Math.round(rect.height) };
        setWorkspaceBounds(nextBounds);
        setPosition((prev) => {
          if (!hasInitializedPos) {
            setHasInitializedPos(true);
            return getCornerPosition('bottom-right', dims, nextBounds, 24);
          }
          return clampFloatingPosition(prev, dims, nextBounds, 12);
        });
      }
    };

    updateSize();
    const ro = new ResizeObserver(updateSize);
    ro.observe(el);
    return () => ro.disconnect();
  }, [dims.width, dims.height, hasInitializedPos]);

  // Real-time 30fps canvas render loop
  useEffect(() => {
    let rafId = 0;
    let frameCount = 0;
    let lastFpsTick = performance.now();
    const startTime = performance.now();

    if (!offscreenCanvasRef.current) {
      offscreenCanvasRef.current = document.createElement('canvas');
    }

    const renderFrame = (now: number) => {
      const canvas = canvasRef.current;
      const offscreen = offscreenCanvasRef.current;
      if (canvas && offscreen) {
        const current = settingsRef.current;
        const targetW = 360;
        const targetH = current.shape === 'Wide' ? 206 : 360;

        if (canvas.width !== targetW || canvas.height !== targetH) {
          canvas.width = targetW;
          canvas.height = targetH;
        }
        if (offscreen.width !== targetW || offscreen.height !== targetH) {
          offscreen.width = targetW;
          offscreen.height = targetH;
        }

        const offCtx = offscreen.getContext('2d', { willReadFrequently: true });
        const mainCtx = canvas.getContext('2d');

        if (offCtx && mainCtx) {
          const timeSec = (now - startTime) / 1000;
          const videoEl = videoRef.current;
          const hasLiveVideo =
            useRealCameraRef.current &&
            videoEl &&
            videoEl.readyState >= 2 &&
            videoEl.videoWidth > 0 &&
            videoEl.videoHeight > 0;

          offCtx.save();
          if (current.mirror) {
            offCtx.translate(targetW, 0);
            offCtx.scale(-1, 1);
          }

          if (hasLiveVideo && videoEl) {
            const vRatio = videoEl.videoWidth / videoEl.videoHeight;
            const cRatio = targetW / targetH;
            let sx = 0;
            let sy = 0;
            let sw = videoEl.videoWidth;
            let sh = videoEl.videoHeight;
            if (vRatio > cRatio) {
              sw = videoEl.videoHeight * cRatio;
              sx = (videoEl.videoWidth - sw) / 2;
            } else {
              sh = videoEl.videoWidth / cRatio;
              sy = (videoEl.videoHeight - sh) / 2;
            }
            offCtx.drawImage(videoEl, sx, sy, sw, sh, 0, 0, targetW, targetH);
          } else {
            drawVirtualSimulatorScene(offCtx, targetW, targetH, timeSec, gazeRef.current);
          }
          offCtx.restore();

          if (current.filter !== 'Normal') {
            const imgData = offCtx.getImageData(0, 0, targetW, targetH);
            applyPixelFilterToBuffer(imgData.data, targetW, targetH, current.filter, timeSec);
            offCtx.putImageData(imgData, 0, 0);
          }

          mainCtx.clearRect(0, 0, targetW, targetH);
          mainCtx.drawImage(offscreen, 0, 0);
          drawAccessoryOverlay(mainCtx, targetW, targetH, current.accessory, current.accessoryOffset, timeSec);
        }
      }

      frameCount++;
      if (now - lastFpsTick >= 1000) {
        setFps(frameCount);
        frameCount = 0;
        lastFpsTick = now;
      }

      rafId = requestAnimationFrame(renderFrame);
    };

    rafId = requestAnimationFrame(renderFrame);
    return () => cancelAnimationFrame(rafId);
  }, [videoRef]);

  const handleWorkspacePointerMove = (e: React.PointerEvent<HTMLDivElement>) => {
    const ws = workspaceRef.current;
    if (ws) {
      const rect = ws.getBoundingClientRect();
      const nx = ((e.clientX - rect.left) / rect.width - 0.5) * 2;
      const ny = ((e.clientY - rect.top) / rect.height - 0.5) * 2;
      gazeRef.current = {
        x: Math.max(-1, Math.min(1, nx)),
        y: Math.max(-1, Math.min(1, ny)),
      };
    }

    if (isDragging && dragStateRef.current) {
      const dx = e.clientX - dragStateRef.current.startX;
      const dy = e.clientY - dragStateRef.current.startY;
      const next = clampFloatingPosition(
        { x: dragStateRef.current.origX + dx, y: dragStateRef.current.origY + dy },
        dims,
        workspaceBounds,
        12
      );
      setPosition(next);
    }
  };

  const handleDragStart = (e: React.PointerEvent<HTMLDivElement>) => {
    if ((e.target as HTMLElement).closest('button')) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    dragStateRef.current = {
      startX: e.clientX,
      startY: e.clientY,
      origX: position.x,
      origY: position.y,
    };
    setIsDragging(true);
  };

  const handleDragEnd = (e: React.PointerEvent<HTMLDivElement>) => {
    if (isDragging) {
      try {
        e.currentTarget.releasePointerCapture(e.pointerId);
      } catch {
        // Ignore if pointer already released
      }
      dragStateRef.current = null;
      setIsDragging(false);
    }
  };

  const snapToCorner = (corner: CornerSnap) => {
    setPosition(getCornerPosition(corner, dims, workspaceBounds, 20));
  };

  const handleCapturePhoto = () => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    onTakeSnapshot(canvas.toDataURL('image/png'));
  };

  const handleTogglePip = async () => {
    setPipNotice(null);
    const canvas = canvasRef.current;
    const pipVideo = pipVideoRef.current;
    if (!canvas || !pipVideo) return;

    try {
      if (document.pictureInPictureElement) {
        await document.exitPictureInPicture();
        setIsPipActive(false);
        return;
      }
      if (!('pictureInPictureEnabled' in document) || !document.pictureInPictureEnabled) {
        setPipNotice('Picture-in-Picture no está disponible en este navegador. Usa la ventana flotante de Windows (.ps1).');
        return;
      }
      const stream = canvas.captureStream(30);
      pipVideo.srcObject = stream;
      await pipVideo.play();
      await pipVideo.requestPictureInPicture();
      setIsPipActive(true);
    } catch {
      setPipNotice('No se pudo abrir la ventana Picture-in-Picture externa aquí. Puedes mover la ventana en el escritorio o usar la app nativa Windows.');
      setIsPipActive(false);
    }
  };

  return (
    <section aria-label="Área de escritorio con ventana flotante" className="flex flex-col h-full">
      {/* Barra de herramientas del escritorio */}
      <div className="flex flex-wrap items-center justify-between gap-3 pb-3">
        <div className="flex items-center gap-2 text-xs text-slate-600">
          <span className="font-medium text-slate-900">Escritorio Windows simulado</span>
          <span aria-hidden="true">·</span>
          <span className="font-mono tabular-nums" data-testid="window-coords">
            Posición {position.x}, {position.y} px
          </span>
          <span aria-hidden="true">·</span>
          <span className="font-mono tabular-nums">{fps} FPS</span>
        </div>

        <div className="flex items-center gap-1.5">
          <span className="text-xs text-slate-500 mr-1 hidden sm:inline">Mover rápido:</span>
          <button
            type="button"
            onClick={() => snapToCorner('top-left')}
            aria-label="Mover arriba a la izquierda"
            className="p-2 rounded-md border border-slate-200 bg-white text-slate-700 hover:bg-slate-100 transition-colors"
          >
            <CornerUpLeft className="w-3.5 h-3.5" />
          </button>
          <button
            type="button"
            onClick={() => snapToCorner('top-right')}
            aria-label="Mover arriba a la derecha"
            className="p-2 rounded-md border border-slate-200 bg-white text-slate-700 hover:bg-slate-100 transition-colors"
          >
            <CornerUpRight className="w-3.5 h-3.5" />
          </button>
          <button
            type="button"
            onClick={() => snapToCorner('center')}
            aria-label="Centrar ventana"
            className="p-2 rounded-md border border-slate-200 bg-white text-slate-700 hover:bg-slate-100 transition-colors"
          >
            <Maximize2 className="w-3.5 h-3.5" />
          </button>
          <button
            type="button"
            onClick={() => snapToCorner('bottom-left')}
            aria-label="Mover abajo a la izquierda"
            className="p-2 rounded-md border border-slate-200 bg-white text-slate-700 hover:bg-slate-100 transition-colors"
          >
            <CornerDownLeft className="w-3.5 h-3.5" />
          </button>
          <button
            type="button"
            onClick={() => snapToCorner('bottom-right')}
            aria-label="Mover abajo a la derecha"
            className="p-2 rounded-md border border-slate-200 bg-white text-slate-700 hover:bg-slate-100 transition-colors"
          >
            <CornerDownRight className="w-3.5 h-3.5" />
          </button>

          <button
            type="button"
            onClick={handleTogglePip}
            className="ml-2 inline-flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium rounded-md border border-slate-200 bg-white text-slate-800 hover:bg-slate-100 transition-colors whitespace-nowrap shrink-0"
          >
            <PictureInPicture2 className="w-3.5 h-3.5 text-blue-600" />
            <span>{isPipActive ? 'Cerrar Flotante OS' : 'Ventana Flotante OS'}</span>
          </button>
        </div>
      </div>

      {cameraError && (
        <div role="alert" className="mb-3 flex items-center justify-between gap-3 rounded-lg border border-amber-300 bg-amber-50 px-3.5 py-2.5 text-xs text-amber-900">
          <span>{cameraError}</span>
          <button
            type="button"
            onClick={onToggleCameraMode}
            className="px-2.5 py-1 rounded bg-amber-900 text-white font-medium whitespace-nowrap shrink-0"
          >
            Usar Simulador
          </button>
        </div>
      )}

      {pipNotice && (
        <div role="status" className="mb-3 rounded-lg border border-slate-200 bg-white px-3.5 py-2 text-xs text-slate-700">
          {pipNotice}
        </div>
      )}

      {/* Lienzo de escritorio simulado con apps abiertas y ventana flotante arrastrable */}
      <div
        ref={workspaceRef}
        onPointerMove={handleWorkspacePointerMove}
        data-testid="desktop-workspace"
        className="relative flex-1 min-h-[460px] rounded-xl border border-slate-200 bg-slate-100 overflow-hidden select-none"
      >
        {/* Fondo sutil simulando un documento/presentación en el PC */}
        <div className="absolute inset-5 flex flex-col gap-4 pointer-events-none opacity-80">
          <div className="flex-1 rounded-lg border border-slate-200 bg-white p-6 flex flex-col justify-between">
            <div className="space-y-3 max-w-md">
              <div className="text-xs font-medium text-slate-400">Presentación de ejemplo · Pantalla compartida</div>
              <div className="text-xl font-semibold text-slate-800 font-display">
                Tu cara siempre visible y cómoda sobre cualquier ventana
              </div>
              <p className="text-sm text-slate-500 leading-relaxed">
                Arrastra tu ventana de cámara a cualquier esquina mientras explicas, grabas pantalla o conversas en tu PC.
              </p>
              <div className="grid grid-cols-3 gap-3 pt-2">
                <div className="h-14 rounded-md bg-slate-100 border border-slate-200" />
                <div className="h-14 rounded-md bg-slate-100 border border-slate-200" />
                <div className="h-14 rounded-md bg-slate-100 border border-slate-200" />
              </div>
            </div>
            <div className="flex items-center justify-between pt-4 border-t border-slate-100 text-xs text-slate-400">
              <span>Diapositiva 1 de 4</span>
              <span>Arrastra el recuadro de tu cámara libremente</span>
            </div>
          </div>
        </div>

        {/* Ventana flotante arrastrable de la cámara */}
        <div
          role="region"
          aria-label="Ventana flotante de cámara"
          data-testid="floating-cam-window"
          onPointerDown={handleDragStart}
          onPointerMove={handleWorkspacePointerMove}
          onPointerUp={handleDragEnd}
          onPointerCancel={handleDragEnd}
          style={{
            width: `${dims.width}px`,
            height: `${dims.height}px`,
            borderRadius: dims.borderRadius,
            transform: `translate3d(${position.x}px, ${position.y}px, 0)`,
            opacity: settings.opacity / 100,
          }}
          className={`absolute top-0 left-0 group overflow-hidden border-2 bg-slate-900 shadow-lg transition-shadow ${
            isDragging ? 'cursor-grabbing border-blue-500' : 'cursor-grab border-white'
          } ${settings.topmost ? 'z-30' : 'z-10'}`}
        >
          <canvas
            ref={canvasRef}
            data-testid="facecam-canvas"
            className="w-full h-full object-cover block"
          />

          {/* Indicador superior discreto de arrastre */}
          <div className="pointer-events-none absolute top-2 inset-x-0 flex justify-center opacity-0 group-hover:opacity-100 transition-opacity duration-150">
            <div className="inline-flex items-center gap-1 rounded-md bg-slate-900/80 px-2 py-0.5 text-[11px] font-medium text-white">
              <GripHorizontal className="w-3 h-3" />
              <span>Mover ventana</span>
            </div>
          </div>

          {/* Barra inferior rápida sobre la cámara */}
          <div className="absolute bottom-2 inset-x-2 flex items-center justify-center gap-1.5 opacity-95 sm:opacity-0 sm:group-hover:opacity-100 transition-opacity duration-150">
            <button
              type="button"
              onClick={() => onUpdateSettings({ mirror: !settings.mirror })}
              aria-label={settings.mirror ? 'Desactivar espejo' : 'Activar espejo'}
              className="p-2 rounded-md bg-slate-900/85 text-white hover:bg-blue-600 transition-colors"
            >
              <FlipHorizontal2 className="w-3.5 h-3.5" />
            </button>
            <button
              type="button"
              onClick={handleCapturePhoto}
              aria-label="Tomar foto instantánea"
              className="p-2 rounded-md bg-slate-900/85 text-white hover:bg-blue-600 transition-colors"
            >
              <Camera className="w-3.5 h-3.5" />
            </button>
            <button
              type="button"
              onClick={() => onUpdateSettings({ topmost: !settings.topmost })}
              aria-label={settings.topmost ? 'Desfijar siempre visible' : 'Fijar siempre visible'}
              className="p-2 rounded-md bg-slate-900/85 text-white hover:bg-blue-600 transition-colors"
            >
              {settings.topmost ? <Pin className="w-3.5 h-3.5" /> : <PinOff className="w-3.5 h-3.5" />}
            </button>
          </div>
        </div>

        {/* Barra de tareas simulada inferior */}
        <div className="absolute bottom-0 inset-x-0 h-8 bg-white/95 border-t border-slate-200 px-3 sm:px-4 flex items-center justify-between gap-2 text-[11px] text-slate-500 pointer-events-none">
          <span className="whitespace-nowrap shrink-0">Windows Desktop</span>
          <span className="font-mono tabular-nums truncate">
            {useRealCamera ? 'Cámara Activa' : 'Simulador'} · {FILTERS.find((f) => f.id === settings.filter)?.label ?? settings.filter}
          </span>
        </div>

        <video ref={pipVideoRef} muted playsInline className="hidden" />
      </div>
    </section>
  );
};
