export type FilterId =
  | 'Normal'
  | 'Comic'
  | 'Thermal'
  | 'Pixel'
  | 'VHS'
  | 'Neon'
  | 'Noir'
  | 'Warm';

export type AccessoryId =
  | 'None'
  | 'Glasses'
  | 'Crown'
  | 'Mustache'
  | 'CatEars'
  | 'Halo'
  | 'Frame';

export type WindowShape = 'Circle' | 'Rounded' | 'Square' | 'Wide';

export type CornerSnap = 'top-left' | 'top-right' | 'bottom-left' | 'bottom-right' | 'center';

export interface FilterOption {
  id: FilterId;
  label: string;
  description: string;
}

export interface AccessoryOption {
  id: AccessoryId;
  label: string;
}

export interface ShapeOption {
  id: WindowShape;
  label: string;
}

export interface Bounds {
  width: number;
  height: number;
}

export interface Position {
  x: number;
  y: number;
}

export interface WindowSettings {
  shape: WindowShape;
  size: number;
  opacity: number;
  mirror: boolean;
  topmost: boolean;
  filter: FilterId;
  accessory: AccessoryId;
  accessoryOffset: number;
}

export const FILTERS: FilterOption[] = [
  { id: 'Normal', label: 'Normal', description: 'Imagen natural sin alteración' },
  { id: 'Comic', label: 'Cómic Pop', description: 'Posterizado de alto contraste' },
  { id: 'Thermal', label: 'Visión Térmica', description: 'Mapa de calor infrarrojo' },
  { id: 'Pixel', label: 'Pixel Art', description: 'Bloques retro de 8 bits' },
  { id: 'VHS', label: 'VHS Retro', description: 'Líneas de barrido y aberración' },
  { id: 'Neon', label: 'Bordes Neón', description: 'Detección de contornos brillante' },
  { id: 'Noir', label: 'Cine Noir', description: 'Blanco y negro dramático' },
  { id: 'Warm', label: 'Tono Cálido', description: 'Luz dorada suave' },
];

export const ACCESSORIES: AccessoryOption[] = [
  { id: 'None', label: 'Sin accesorio' },
  { id: 'Glasses', label: 'Gafas Cool' },
  { id: 'Crown', label: 'Corona Real' },
  { id: 'Mustache', label: 'Bigote Retro' },
  { id: 'CatEars', label: 'Orejas de Gato' },
  { id: 'Halo', label: 'Aureola' },
  { id: 'Frame', label: 'Marco Streamer' },
];

export const SHAPES: ShapeOption[] = [
  { id: 'Circle', label: 'Círculo' },
  { id: 'Rounded', label: 'Redondeado' },
  { id: 'Square', label: 'Cuadrado' },
  { id: 'Wide', label: 'Panorámico 16:9' },
];

export const DEFAULT_SETTINGS: WindowSettings = {
  shape: 'Rounded',
  size: 260,
  opacity: 100,
  mirror: true,
  topmost: true,
  filter: 'Normal',
  accessory: 'Glasses',
  accessoryOffset: 0,
};

export function getShapeDimensions(size: number, shape: WindowShape): { width: number; height: number; borderRadius: string } {
  const clamped = Math.max(140, Math.min(420, Math.round(size)));
  switch (shape) {
    case 'Circle':
      return { width: clamped, height: clamped, borderRadius: '9999px' };
    case 'Square':
      return { width: clamped, height: clamped, borderRadius: '6px' };
    case 'Wide':
      return {
        width: Math.round(clamped * 1.4),
        height: Math.round(clamped * 0.8),
        borderRadius: '14px',
      };
    case 'Rounded':
    default:
      return { width: clamped, height: clamped, borderRadius: '26px' };
  }
}

export function clampFloatingPosition(
  pos: Position,
  winDims: Bounds,
  workspaceBounds: Bounds,
  margin = 12
): Position {
  const maxX = Math.max(margin, workspaceBounds.width - winDims.width - margin);
  const maxY = Math.max(margin, workspaceBounds.height - winDims.height - margin);
  return {
    x: Math.round(Math.max(margin, Math.min(maxX, pos.x))),
    y: Math.round(Math.max(margin, Math.min(maxY, pos.y))),
  };
}

export function getCornerPosition(
  corner: CornerSnap,
  winDims: Bounds,
  workspaceBounds: Bounds,
  margin = 20
): Position {
  switch (corner) {
    case 'top-left':
      return clampFloatingPosition({ x: margin, y: margin }, winDims, workspaceBounds, margin);
    case 'top-right':
      return clampFloatingPosition(
        { x: workspaceBounds.width - winDims.width - margin, y: margin },
        winDims,
        workspaceBounds,
        margin
      );
    case 'bottom-left':
      return clampFloatingPosition(
        { x: margin, y: workspaceBounds.height - winDims.height - margin },
        winDims,
        workspaceBounds,
        margin
      );
    case 'center':
      return clampFloatingPosition(
        {
          x: (workspaceBounds.width - winDims.width) / 2,
          y: (workspaceBounds.height - winDims.height) / 2,
        },
        winDims,
        workspaceBounds,
        margin
      );
    case 'bottom-right':
    default:
      return clampFloatingPosition(
        {
          x: workspaceBounds.width - winDims.width - margin,
          y: workspaceBounds.height - winDims.height - margin,
        },
        winDims,
        workspaceBounds,
        margin
      );
  }
}
