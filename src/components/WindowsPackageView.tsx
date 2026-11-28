import React, { useState } from 'react';
import { Check, Copy, Download, FileCode2, Terminal } from 'lucide-react';
import { WINDOWS_SOURCE_FILES } from '../data/windowsFiles';

export const WindowsPackageView: React.FC = () => {
  const [selectedPath, setSelectedPath] = useState<string>(WINDOWS_SOURCE_FILES[0].path);
  const [copiedKey, setCopiedKey] = useState<string | null>(null);

  const activeFile = WINDOWS_SOURCE_FILES.find((f) => f.path === selectedPath) ?? WINDOWS_SOURCE_FILES[0];
  const oneLineCmd = 'irm https://raw.githubusercontent.com/<OWNER>/WinFaceCam/main/bootstrap.ps1 | iex';

  const handleCopy = async (key: string, text: string) => {
    try {
      await navigator.clipboard.writeText(text);
      setCopiedKey(key);
      setTimeout(() => setCopiedKey(null), 1800);
    } catch {
      setCopiedKey(null);
    }
  };

  const handleDownloadFile = (fileName: string, content: string) => {
    const blob = new Blob([content], { type: 'text/plain;charset=utf-8' });
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = fileName.split('/').pop() || 'script.ps1';
    a.click();
    URL.revokeObjectURL(url);
  };

  return (
    <section aria-label="Código nativo para Windows 10 y 11" className="flex flex-col gap-5">
      {/* Comando Zero-Install */}
      <div className="rounded-xl border border-slate-200 bg-white p-5 flex flex-col md:flex-row md:items-center justify-between gap-4">
        <div className="space-y-1">
          <div className="flex items-center gap-2 text-sm font-semibold text-slate-900">
            <Terminal className="w-4 h-4 text-blue-600" />
            <span>Ejecución directa en Windows 10 / 11 (Zero-Install PowerShell + WPF)</span>
          </div>
          <p className="text-xs text-slate-600">
            Sin ejecutables externos ni instaladores. Funciona en PowerShell 5.1 y 7+ sin pedir permisos de Administrador.
          </p>
        </div>

        <div className="flex items-center gap-2 bg-slate-900 text-slate-100 rounded-lg px-3.5 py-2.5 text-xs font-mono">
          <code className="truncate max-w-[380px]">{oneLineCmd}</code>
          <button
            type="button"
            onClick={() => handleCopy('oneliner', oneLineCmd)}
            aria-label="Copiar comando de PowerShell"
            className="p-1.5 rounded bg-slate-800 hover:bg-blue-600 text-white transition-colors shrink-0"
          >
            {copiedKey === 'oneliner' ? <Check className="w-3.5 h-3.5" /> : <Copy className="w-3.5 h-3.5" />}
          </button>
        </div>
      </div>

      {/* Explorador de archivos del repositorio Windows */}
      <div className="grid grid-cols-1 lg:grid-cols-12 gap-4">
        <div className="lg:col-span-4 rounded-xl border border-slate-200 bg-white p-3 flex flex-col gap-1">
          <div className="px-2 py-1.5 text-xs font-semibold text-slate-500">
            Archivos del paquete Windows ({WINDOWS_SOURCE_FILES.length})
          </div>
          {WINDOWS_SOURCE_FILES.map((file) => {
            const active = file.path === activeFile.path;
            return (
              <button
                key={file.path}
                type="button"
                onClick={() => setSelectedPath(file.path)}
                aria-pressed={active}
                className={`w-full text-left px-3 py-2.5 rounded-lg transition-colors flex flex-col gap-0.5 ${
                  active ? 'bg-blue-50 text-blue-900 border border-blue-200' : 'hover:bg-slate-50 text-slate-800 border border-transparent'
                }`}
              >
                <div className="flex items-center gap-2 text-xs font-mono font-medium truncate">
                  <FileCode2 className="w-3.5 h-3.5 shrink-0 text-slate-500" />
                  <span className="truncate">{file.path}</span>
                </div>
                <span className="text-[11px] text-slate-500 pl-5 truncate">{file.role}</span>
              </button>
            );
          })}
        </div>

        <div className="lg:col-span-8 rounded-xl border border-slate-200 bg-slate-900 text-slate-100 overflow-hidden flex flex-col">
          <div className="flex items-center justify-between gap-3 px-4 py-3 border-b border-slate-800 bg-slate-950">
            <div className="min-w-0">
              <div className="text-xs font-mono font-medium text-white truncate">{activeFile.path}</div>
              <div className="text-[11px] text-slate-400 truncate">{activeFile.role}</div>
            </div>
            <div className="flex items-center gap-2 shrink-0">
              <button
                type="button"
                onClick={() => handleCopy(activeFile.path, activeFile.content)}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-md bg-slate-800 hover:bg-slate-700 text-xs font-medium text-white transition-colors"
              >
                {copiedKey === activeFile.path ? <Check className="w-3.5 h-3.5" /> : <Copy className="w-3.5 h-3.5" />}
                <span>{copiedKey === activeFile.path ? 'Copiado' : 'Copiar'}</span>
              </button>
              <button
                type="button"
                onClick={() => handleDownloadFile(activeFile.path, activeFile.content)}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-md bg-blue-600 hover:bg-blue-500 text-xs font-medium text-white transition-colors"
              >
                <Download className="w-3.5 h-3.5" />
                <span>Descargar</span>
              </button>
            </div>
          </div>

          <pre className="p-4 text-xs font-mono leading-relaxed overflow-auto max-h-[540px] text-slate-200">
            <code>{activeFile.content}</code>
          </pre>
        </div>
      </div>
    </section>
  );
};
