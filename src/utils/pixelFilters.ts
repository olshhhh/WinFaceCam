import type { AccessoryId, FilterId } from './camConfig';

export function applyPixelFilterToBuffer(
  data: Uint8ClampedArray,
  width: number,
  height: number,
  filterId: FilterId,
  timeSec: number
): void {
  if (filterId === 'Normal') return;

  if (filterId === 'Pixel') {
    const block = Math.max(6, Math.floor(Math.min(width, height) / 28));
    for (let by = 0; by < height; by += block) {
      for (let bx = 0; bx < width; bx += block) {
        const sy = Math.min(height - 1, by + (block >> 1));
        const sx = Math.min(width - 1, bx + (block >> 1));
        const sIdx = (sy * width + sx) * 4;
        const cr = data[sIdx];
        const cg = data[sIdx + 1];
        const cb = data[sIdx + 2];

        const maxY = Math.min(height, by + block);
        const maxX = Math.min(width, bx + block);
        for (let y = by; y < maxY; y++) {
          for (let x = bx; x < maxX; x++) {
            const idx = (y * width + x) * 4;
            data[idx] = cr;
            data[idx + 1] = cg;
            data[idx + 2] = cb;
          }
        }
      }
    }
    return;
  }

  if (filterId === 'Neon') {
    const copy = new Uint8ClampedArray(data);
    for (let y = 1; y < height - 1; y++) {
      for (let x = 1; x < width - 1; x++) {
        const idx = (y * width + x) * 4;
        const right = idx + 4;
        const down = idx + width * 4;

        const lumC = (copy[idx] + copy[idx + 1] + copy[idx + 2]) / 3;
        const lumR = (copy[right] + copy[right + 1] + copy[right + 2]) / 3;
        const lumD = (copy[down] + copy[down + 1] + copy[down + 2]) / 3;

        const edge = Math.min(255, (Math.abs(lumC - lumR) + Math.abs(lumC - lumD)) * 4);
        data[idx] = Math.min(255, edge * 0.28);
        data[idx + 1] = Math.min(255, edge * 0.78);
        data[idx + 2] = Math.min(255, edge);
      }
    }
    return;
  }

  const vhsShift = Math.round(Math.sin(timeSec * 8) * 3) + 4;

  for (let y = 0; y < height; y++) {
    const scanDark = filterId === 'VHS' && y % 4 === 0;
    for (let x = 0; x < width; x++) {
      const idx = (y * width + x) * 4;
      let r = data[idx];
      let g = data[idx + 1];
      let b = data[idx + 2];

      if (filterId === 'Comic') {
        r = Math.floor(r / 64) * 85;
        g = Math.floor(g / 64) * 85;
        b = Math.floor(b / 64) * 85;
      } else if (filterId === 'Thermal') {
        const lum = (r * 30 + g * 59 + b * 11) / 100;
        if (lum < 64) {
          r = 12;
          g = lum * 2;
          b = 120 + lum * 2;
        } else if (lum < 140) {
          r = (lum - 64) * 3;
          g = 220 - (lum - 64);
          b = 40;
        } else {
          r = 255;
          g = Math.min(255, 110 + (lum - 140));
          b = Math.min(255, (lum - 140) * 2);
        }
      } else if (filterId === 'Noir') {
        const lum = (r * 30 + g * 59 + b * 11) / 100;
        const contrast = Math.max(0, Math.min(255, ((lum - 128) * 1.4) + 128));
        r = contrast;
        g = contrast;
        b = contrast;
      } else if (filterId === 'Warm') {
        r = Math.min(255, r + 28);
        g = Math.min(255, g + 12);
        b = Math.max(0, b - 18);
      } else if (filterId === 'VHS') {
        const sx = Math.min(width - 1, x + vhsShift);
        const rIdx = (y * width + sx) * 4;
        r = data[rIdx];
        if (scanDark) {
          r *= 0.7;
          g *= 0.7;
          b *= 0.7;
        }
      }

      data[idx] = r;
      data[idx + 1] = g;
      data[idx + 2] = b;
    }
  }
}

export function drawVirtualSimulatorScene(
  ctx: CanvasRenderingContext2D,
  width: number,
  height: number,
  timeSec: number,
  gazeOffset: { x: number; y: number }
): void {
  // Studio backdrop gradient
  const grad = ctx.createLinearGradient(0, 0, 0, height);
  grad.addColorStop(0, '#1e293b');
  grad.addColorStop(1, '#0f172a');
  ctx.fillStyle = grad;
  ctx.fillRect(0, 0, width, height);

  // Subtle ambient studio ring light reflection
  const glow = ctx.createRadialGradient(width * 0.5, height * 0.42, 10, width * 0.5, height * 0.42, width * 0.52);
  glow.addColorStop(0, 'rgba(59, 130, 246, 0.18)');
  glow.addColorStop(1, 'rgba(15, 23, 42, 0)');
  ctx.fillStyle = glow;
  ctx.fillRect(0, 0, width, height);

  const cx = width * 0.5 + Math.sin(timeSec * 0.9) * (width * 0.018) + gazeOffset.x * (width * 0.04);
  const cy = height * 0.48 + Math.cos(timeSec * 1.1) * (height * 0.015) + gazeOffset.y * (height * 0.03);
  const faceR = Math.min(width, height) * 0.25;

  // Shoulders / Hoodie
  ctx.fillStyle = '#2563eb';
  ctx.beginPath();
  ctx.ellipse(cx, cy + faceR * 1.55, faceR * 1.65, faceR * 1.05, 0, Math.PI, Math.PI * 2);
  ctx.fill();

  // Neck
  ctx.fillStyle = '#eab38f';
  ctx.fillRect(cx - faceR * 0.24, cy + faceR * 0.72, faceR * 0.48, faceR * 0.5);

  // Hair back
  ctx.fillStyle = '#1e293b';
  ctx.beginPath();
  ctx.arc(cx, cy - faceR * 0.14, faceR * 1.06, Math.PI * 0.92, Math.PI * 2.08);
  ctx.fill();

  // Ears
  ctx.fillStyle = '#eab38f';
  ctx.beginPath();
  ctx.ellipse(cx - faceR * 0.96, cy + faceR * 0.05, faceR * 0.14, faceR * 0.24, 0, 0, Math.PI * 2);
  ctx.ellipse(cx + faceR * 0.96, cy + faceR * 0.05, faceR * 0.14, faceR * 0.24, 0, 0, Math.PI * 2);
  ctx.fill();

  // Face oval
  const skinGrad = ctx.createRadialGradient(cx - faceR * 0.2, cy - faceR * 0.2, faceR * 0.1, cx, cy, faceR * 1.1);
  skinGrad.addColorStop(0, '#fcd5b5');
  skinGrad.addColorStop(1, '#e8ae85');
  ctx.fillStyle = skinGrad;
  ctx.beginPath();
  ctx.ellipse(cx, cy, faceR * 0.92, faceR * 1.04, 0, 0, Math.PI * 2);
  ctx.fill();

  // Hair fringe
  ctx.fillStyle = '#0f172a';
  ctx.beginPath();
  ctx.ellipse(cx, cy - faceR * 0.72, faceR * 0.9, faceR * 0.38, -0.06, Math.PI, Math.PI * 2);
  ctx.fill();

  // Blush
  ctx.fillStyle = 'rgba(244, 114, 182, 0.24)';
  ctx.beginPath();
  ctx.ellipse(cx - faceR * 0.48, cy + faceR * 0.18, faceR * 0.16, faceR * 0.09, 0, 0, Math.PI * 2);
  ctx.ellipse(cx + faceR * 0.48, cy + faceR * 0.18, faceR * 0.16, faceR * 0.09, 0, 0, Math.PI * 2);
  ctx.fill();

  // Eyes + natural blink
  const blinkPhase = Math.sin(timeSec * 0.72);
  const eyeScaleY = Math.abs(blinkPhase) < 0.07 ? 0.12 : 1;
  const eyeY = cy - faceR * 0.08;
  const eyeOffsetX = faceR * 0.34;
  const pupilDx = gazeOffset.x * (faceR * 0.05);
  const pupilDy = gazeOffset.y * (faceR * 0.04);

  for (const side of [-1, 1]) {
    const ex = cx + side * eyeOffsetX;
    // Eyebrow
    ctx.strokeStyle = '#0f172a';
    ctx.lineWidth = Math.max(2.5, faceR * 0.065);
    ctx.lineCap = 'round';
    ctx.beginPath();
    ctx.moveTo(ex - faceR * 0.16, eyeY - faceR * 0.2);
    ctx.quadraticCurveTo(ex, eyeY - faceR * 0.27, ex + faceR * 0.16, eyeY - faceR * 0.2);
    ctx.stroke();

    // Eye white
    ctx.fillStyle = '#ffffff';
    ctx.beginPath();
    ctx.ellipse(ex, eyeY, faceR * 0.14, faceR * 0.12 * eyeScaleY, 0, 0, Math.PI * 2);
    ctx.fill();

    if (eyeScaleY > 0.3) {
      // Iris / Pupil
      ctx.fillStyle = '#0f172a';
      ctx.beginPath();
      ctx.arc(ex + pupilDx, eyeY + pupilDy, faceR * 0.075, 0, Math.PI * 2);
      ctx.fill();

      ctx.fillStyle = '#ffffff';
      ctx.beginPath();
      ctx.arc(ex + pupilDx - faceR * 0.025, eyeY + pupilDy - faceR * 0.025, faceR * 0.024, 0, Math.PI * 2);
      ctx.fill();
    }
  }

  // Nose
  ctx.strokeStyle = 'rgba(180, 110, 75, 0.55)';
  ctx.lineWidth = Math.max(2, faceR * 0.04);
  ctx.beginPath();
  ctx.moveTo(cx, cy - faceR * 0.02);
  ctx.quadraticCurveTo(cx + faceR * 0.07, cy + faceR * 0.15, cx, cy + faceR * 0.2);
  ctx.stroke();

  // Friendly Smile
  ctx.strokeStyle = '#991b1b';
  ctx.lineWidth = Math.max(2.5, faceR * 0.055);
  ctx.beginPath();
  ctx.arc(cx, cy + faceR * 0.26, faceR * 0.32, 0.18 * Math.PI, 0.82 * Math.PI);
  ctx.stroke();
}

export function drawAccessoryOverlay(
  ctx: CanvasRenderingContext2D,
  width: number,
  height: number,
  accessoryId: AccessoryId,
  offsetY: number,
  timeSec: number
): void {
  if (accessoryId === 'None') return;

  const cx = width * 0.5;
  const cy = height * 0.45 + (offsetY * height) / 320;
  const scale = Math.min(width, height) / 260;

  ctx.save();

  if (accessoryId === 'Glasses') {
    const lensW = 46 * scale;
    const lensH = 26 * scale;
    const gap = 12 * scale;
    ctx.fillStyle = 'rgba(15, 23, 42, 0.86)';
    ctx.strokeStyle = '#ffffff';
    ctx.lineWidth = Math.max(2, 2.5 * scale);

    for (const side of [-1, 1]) {
      const lx = side < 0 ? cx - gap * 0.5 - lensW : cx + gap * 0.5;
      const ly = cy - 18 * scale;
      ctx.beginPath();
      ctx.roundRect(lx, ly, lensW, lensH, 6 * scale);
      ctx.fill();
      ctx.stroke();

      // Cool reflection streak
      ctx.strokeStyle = 'rgba(56, 189, 248, 0.65)';
      ctx.lineWidth = Math.max(1.5, 2 * scale);
      ctx.beginPath();
      ctx.moveTo(lx + 8 * scale, ly + lensH - 6 * scale);
      ctx.lineTo(lx + 18 * scale, ly + 6 * scale);
      ctx.stroke();
      ctx.strokeStyle = '#ffffff';
      ctx.lineWidth = Math.max(2, 2.5 * scale);
    }

    // Bridge
    ctx.fillStyle = '#ffffff';
    ctx.fillRect(cx - gap * 0.5, cy - 10 * scale, gap, 4 * scale);
  } else if (accessoryId === 'Crown') {
    const baseY = cy - 52 * scale;
    const topY = cy - 96 * scale;
    ctx.fillStyle = '#facc15';
    ctx.strokeStyle = '#b45309';
    ctx.lineWidth = Math.max(2, 2.2 * scale);
    ctx.beginPath();
    ctx.moveTo(cx - 44 * scale, baseY);
    ctx.lineTo(cx - 50 * scale, topY + 12 * scale);
    ctx.lineTo(cx - 20 * scale, baseY - 18 * scale);
    ctx.lineTo(cx, topY);
    ctx.lineTo(cx + 20 * scale, baseY - 18 * scale);
    ctx.lineTo(cx + 50 * scale, topY + 12 * scale);
    ctx.lineTo(cx + 44 * scale, baseY);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    // Jewel
    ctx.fillStyle = '#2563eb';
    ctx.beginPath();
    ctx.arc(cx, baseY - 11 * scale, 4.5 * scale, 0, Math.PI * 2);
    ctx.fill();
  } else if (accessoryId === 'Mustache') {
    ctx.fillStyle = '#1e293b';
    ctx.beginPath();
    ctx.ellipse(cx - 17 * scale, cy + 28 * scale, 18 * scale, 8 * scale, -0.18, 0, Math.PI * 2);
    ctx.ellipse(cx + 17 * scale, cy + 28 * scale, 18 * scale, 8 * scale, 0.18, 0, Math.PI * 2);
    ctx.fill();
  } else if (accessoryId === 'CatEars') {
    for (const side of [-1, 1]) {
      const bx = cx + side * 42 * scale;
      const by = cy - 52 * scale;
      ctx.fillStyle = '#0f172a';
      ctx.strokeStyle = '#f472b6';
      ctx.lineWidth = Math.max(2, 3 * scale);
      ctx.beginPath();
      ctx.moveTo(bx - 20 * scale, by);
      ctx.lineTo(bx + side * 8 * scale, by - 40 * scale);
      ctx.lineTo(bx + 20 * scale, by);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
    }
  } else if (accessoryId === 'Halo') {
    const bob = Math.sin(timeSec * 3) * 3 * scale;
    ctx.strokeStyle = '#facc15';
    ctx.lineWidth = Math.max(3, 5 * scale);
    ctx.beginPath();
    ctx.ellipse(cx, cy - 86 * scale + bob, 46 * scale, 11 * scale, 0, 0, Math.PI * 2);
    ctx.stroke();
  } else if (accessoryId === 'Frame') {
    ctx.strokeStyle = '#2563eb';
    ctx.lineWidth = Math.max(4, 6 * scale);
    ctx.beginPath();
    ctx.roundRect(6, 6, width - 12, height - 12, 14);
    ctx.stroke();
  }

  ctx.restore();
}
