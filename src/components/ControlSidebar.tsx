import React from 'react';
import { Download, Trash2, Video, Sparkles } from 'lucide-react';
import { ACCESSORIES, FILTERS, SHAPES } from '../utils/camConfig';
import type { WindowSettings } from '../utils/camConfig';

export interface SnapshotItem {
  id: string;
  dataUrl: string;
  filterLabel: string;
  createdAt: string;
}

interface ControlSidebarProps {
  settings: WindowSettings;
  useRealCamera: boolean;
  snapshots: SnapshotItem[];
  onUpdateSettings: (partial: Partial<WindowSettings>) => void;
  onToggleCameraMode: () => void;
  onDeleteSnapshot: (id: string) => void;
}

export const ControlSidebar: React.FC<ControlSidebarProps> = ({
  settings,
  useRealCamera,
  snapshots,
  onUpdateSettings,
  onToggleCameraMode,
  onDeleteSnapshot,
}) => {
  const activeFilterLabel = FILTERS.find((f) => f.id === settings.filter)?.label ?? settings.filter;
  const activeAccessoryLabel = ACCESSORIES.find((a) => a.id === settings.accessory)?.label ?? settings.accessory;

  return (
    <aside
      aria-label="Controles de cámara, filtros y ventana flotante"
      className="w-full lg:w-[360px] shrink-0 rounded-xl border border-slate-200 bg-white p-5 flex flex-col gap-5 lg:overflow-y-auto lg:max-h-[calc(100vh-116px)]"
    >
      {/* Fuente de video */}
      <div className="space-y-2.5">
        <div className="flex items-center justify-between">
          <h2 className="text-sm font-semibold text-slate-900">Fuente de cámara</h2>
          <span className="text-xs text-slate-500">
            {useRealCamera ? 'Webcam física' : 'Simulador'}
          </span>
        </div>
        <button
          type="button"
          onClick={onToggleCameraMode}
          className={`w-full flex items-center justify-center gap-2 px-4 py-2.5 rounded-lg text-sm font-medium transition-colors whitespace-nowrap ${
            useRealCamera
              ? 'bg-slate-900 text-white hover:bg-slate-800'
              : 'bg-blue-600 text-white hover:bg-blue-700'
          }`}
        >
          {useRealCamera ? <Sparkles className="w-4 h-4" /> : <Video className="w-4 h-4" />}
          <span>{useRealCamera ? 'Cambiar a Simulador de Prueba' : 'Conectar mi Cámara Web'}</span>
        </button>
      </div>

      <hr className="border-slate-100" />

      {/* Forma y comodidad de ventana */}
      <div className="space-y-3">
        <h2 className="text-sm font-semibold text-slate-900">Forma y comodidad</h2>

        <div className="grid grid-cols-2 gap-1.5" role="group" aria-label="Forma de la ventana">
          {SHAPES.map((shape) => {
            const active = settings.shape === shape.id;
            return (
              <button
                key={shape.id}
                type="button"
                onClick={() => onUpdateSettings({ shape: shape.id })}
                aria-pressed={active}
                className={`px-3 py-2 rounded-md text-xs font-medium border transition-colors whitespace-nowrap ${
                  active
                    ? 'bg-blue-600 text-white border-blue-600'
                    : 'bg-slate-50 text-slate-700 border-slate-200 hover:bg-slate-100'
                }`}
              >
                {shape.label}
              </button>
            );
          })}
        </div>

        <div className="space-y-1">
          <div className="flex items-center justify-between text-xs">
            <label htmlFor="size-slider" className="text-slate-600 font-medium">Tamaño de ventana</label>
            <span className="font-mono tabular-nums text-slate-900">{settings.size} px</span>
          </div>
          <input
            id="size-slider"
            type="range"
            min={160}
            max={380}
            step={10}
            value={settings.size}
            onChange={(e) => onUpdateSettings({ size: Number(e.target.value) })}
            className="w-full accent-blue-600"
          />
        </div>

        <div className="space-y-1">
          <div className="flex items-center justify-between text-xs">
            <label htmlFor="opacity-slider" className="text-slate-600 font-medium">Opacidad</label>
            <span className="font-mono tabular-nums text-slate-900">{settings.opacity}%</span>
          </div>
          <input
            id="opacity-slider"
            type="range"
            min={55}
            max={100}
            step={5}
            value={settings.opacity}
            onChange={(e) => onUpdateSettings({ opacity: Number(e.target.value) })}
            className="w-full accent-blue-600"
          />
        </div>

        <div className="flex flex-col gap-2 pt-1">
          <label className="flex items-center justify-between text-xs text-slate-700 cursor-pointer">
            <span>Modo Espejo (horizontal)</span>
            <input
              type="checkbox"
              checked={settings.mirror}
              onChange={(e) => onUpdateSettings({ mirror: e.target.checked })}
              className="w-4 h-4 accent-blue-600 rounded"
            />
          </label>
          <label className="flex items-center justify-between text-xs text-slate-700 cursor-pointer">
            <span>Siempre visible encima de otras ventanas</span>
            <input
              type="checkbox"
              checked={settings.topmost}
              onChange={(e) => onUpdateSettings({ topmost: e.target.checked })}
              className="w-4 h-4 accent-blue-600 rounded"
            />
          </label>
        </div>
      </div>

      <hr className="border-slate-100" />

      {/* Filtros divertidos */}
      <div className="space-y-2.5">
        <div className="flex items-center justify-between">
          <h2 className="text-sm font-semibold text-slate-900">Filtros divertidos</h2>
          <span className="text-xs text-slate-500">{activeFilterLabel}</span>
        </div>
        <div className="grid grid-cols-2 gap-1.5" role="group" aria-label="Filtros visuales">
          {FILTERS.map((f) => {
            const active = settings.filter === f.id;
            return (
              <button
                key={f.id}
                type="button"
                onClick={() => onUpdateSettings({ filter: f.id })}
                aria-pressed={active}
                title={f.description}
                className={`px-3 py-2 rounded-md text-xs font-medium border text-left transition-colors truncate ${
                  active
                    ? 'bg-blue-600 text-white border-blue-600'
                    : 'bg-slate-50 text-slate-700 border-slate-200 hover:bg-slate-100'
                }`}
              >
                {f.label}
              </button>
            );
          })}
        </div>
      </div>

      <hr className="border-slate-100" />

      {/* Accesorios divertidos */}
      <div className="space-y-2.5">
        <div className="flex items-center justify-between">
          <h2 className="text-sm font-semibold text-slate-900">Accesorios en la cara</h2>
          <span className="text-xs text-slate-500">{activeAccessoryLabel}</span>
        </div>
        <div className="grid grid-cols-2 gap-1.5" role="group" aria-label="Accesorios divertidos">
          {ACCESSORIES.map((acc) => {
            const active = settings.accessory === acc.id;
            return (
              <button
                key={acc.id}
                type="button"
                onClick={() => onUpdateSettings({ accessory: acc.id })}
                aria-pressed={active}
                className={`px-3 py-2 rounded-md text-xs font-medium border text-left transition-colors truncate ${
                  active
                    ? 'bg-slate-900 text-white border-slate-900'
                    : 'bg-slate-50 text-slate-700 border-slate-200 hover:bg-slate-100'
                }`}
              >
                {acc.label}
              </button>
            );
          })}
        </div>

        <div className="space-y-1 pt-1">
          <div className="flex items-center justify-between text-xs">
            <label htmlFor="offset-slider" className="text-slate-600 font-medium">Ajuste vertical del accesorio</label>
            <span className="font-mono tabular-nums text-slate-900">{settings.accessoryOffset} px</span>
          </div>
          <input
            id="offset-slider"
            type="range"
            min={-80}
            max={80}
            step={5}
            value={settings.accessoryOffset}
            onChange={(e) => onUpdateSettings({ accessoryOffset: Number(e.target.value) })}
            className="w-full accent-blue-600"
          />
        </div>
      </div>

      {/* Galería de fotos tomadas */}
      {snapshots.length > 0 && (
        <>
          <hr className="border-slate-100" />
          <div className="space-y-2.5">
            <div className="flex items-center justify-between">
              <h2 className="text-sm font-semibold text-slate-900">Fotos capturadas</h2>
              <span className="text-xs font-mono tabular-nums text-slate-500">{snapshots.length}</span>
            </div>
            <div className="grid grid-cols-2 gap-2">
              {snapshots.map((snap) => (
                <div key={snap.id} className="rounded-lg border border-slate-200 overflow-hidden bg-slate-50">
                  <img
                    src={snap.dataUrl}
                    alt={`Captura con filtro ${snap.filterLabel}`}
                    className="w-full h-24 object-cover"
                  />
                  <div className="flex items-center justify-between px-2 py-1.5 text-[11px] text-slate-600">
                    <span className="truncate">{snap.filterLabel}</span>
                    <div className="flex items-center gap-1 shrink-0">
                      <a
                        href={snap.dataUrl}
                        download={`FaceCam_${snap.id}.png`}
                        aria-label={`Descargar foto ${snap.filterLabel}`}
                        className="p-1 text-slate-600 hover:text-blue-600"
                      >
                        <Download className="w-3.5 h-3.5" />
                      </a>
                      <button
                        type="button"
                        onClick={() => onDeleteSnapshot(snap.id)}
                        aria-label={`Eliminar foto ${snap.filterLabel}`}
                        className="p-1 text-slate-600 hover:text-red-600"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </>
      )}
    </aside>
  );
};
