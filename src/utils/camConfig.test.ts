import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import {
  FILTERS,
  ACCESSORIES,
  SHAPES,
  clampFloatingPosition,
  getCornerPosition,
  getShapeDimensions,
} from './camConfig';
import { applyPixelFilterToBuffer } from './pixelFilters';

test('getShapeDimensions computes correct square, circle, and 16:9 wide dimensions', () => {
  const circle = getShapeDimensions(260, 'Circle');
  assert.equal(circle.width, 260);
  assert.equal(circle.height, 260);
  assert.equal(circle.borderRadius, '9999px');

  const wide = getShapeDimensions(250, 'Wide');
  assert.equal(wide.width, 350);
  assert.equal(wide.height, 200);
});

test('clampFloatingPosition keeps floating camera window inside desktop workspace bounds', () => {
  const dims = { width: 260, height: 260 };
  const workspace = { width: 900, height: 600 };

  const clampedNeg = clampFloatingPosition({ x: -50, y: -20 }, dims, workspace, 12);
  assert.equal(clampedNeg.x, 12);
  assert.equal(clampedNeg.y, 12);

  const clampedOver = clampFloatingPosition({ x: 1200, y: 900 }, dims, workspace, 12);
  assert.equal(clampedOver.x, 900 - 260 - 12);
  assert.equal(clampedOver.y, 600 - 260 - 12);
});

test('getCornerPosition snaps to bottom-right and center cleanly', () => {
  const dims = { width: 200, height: 200 };
  const workspace = { width: 800, height: 600 };

  const br = getCornerPosition('bottom-right', dims, workspace, 20);
  assert.equal(br.x, 580);
  assert.equal(br.y, 380);

  const center = getCornerPosition('center', dims, workspace, 20);
  assert.equal(center.x, 300);
  assert.equal(center.y, 200);
});

test('applyPixelFilterToBuffer transforms pixel data for Noir and Comic filters', () => {
  // 2x2 RGBA buffer
  const buf = new Uint8ClampedArray([
    200, 100, 50, 255,
    40, 210, 90, 255,
    120, 120, 120, 255,
    250, 250, 250, 255,
  ]);
  const copy = new Uint8ClampedArray(buf);
  applyPixelFilterToBuffer(copy, 2, 2, 'Noir', 0);
  assert.equal(copy[0], copy[1]);
  assert.equal(copy[1], copy[2]);

  const comic = new Uint8ClampedArray(buf);
  applyPixelFilterToBuffer(comic, 2, 2, 'Comic', 0);
  assert.equal(comic[0] % 85, 0);
});

test('bootstrap.ps1 manifestFiles matches all existing Windows source files', () => {
  const root = path.resolve(import.meta.dirname, '../..');
  const bootRaw = fs.readFileSync(path.join(root, 'bootstrap.ps1'), 'utf8');
  const match = bootRaw.match(/\$manifestFiles\s*=\s*@\(([\s\S]*?)\)/);
  assert.ok(match, 'bootstrap.ps1 must define $manifestFiles');
  const entries = [...match[1].matchAll(/'([^']+)'/g)].map((m) => m[1]);
  assert.ok(entries.length >= 10);
  for (const rel of entries) {
    const abs = path.join(root, rel);
    assert.equal(fs.existsSync(abs), true, `Missing manifest file: ${rel}`);
  }
  assert.ok(FILTERS.length >= 8);
  assert.ok(ACCESSORIES.length >= 7);
  assert.ok(SHAPES.length >= 4);
});

test('Windows PowerShell and WPF XAML files obey StrictMode and zero-closure rules', () => {
  const root = path.resolve(import.meta.dirname, '../..');
  const guiPsm1 = fs.readFileSync(path.join(root, 'UI/GuiController.psm1'), 'utf8');
  const mainXaml = fs.readFileSync(path.join(root, 'UI/MainWindow.xaml'), 'utf8');
  const overlayXaml = fs.readFileSync(path.join(root, 'UI/OverlayWindow.xaml'), 'utf8');

  assert.equal(guiPsm1.includes('.GetNewClosure('), false, 'GuiController.psm1 must not use .GetNewClosure()');
  assert.equal(guiPsm1.includes('Dispatcher.Invoke'), false, 'GuiController.psm1 must not use Dispatcher.Invoke');
  assert.equal(guiPsm1.includes('Get-WmiObject'), false, 'Must not use Get-WmiObject');

  for (const xaml of [mainXaml, overlayXaml]) {
    assert.equal(xaml.includes('x:Class'), false, 'XAML must not contain x:Class');
    assert.equal(xaml.includes('DropShadowEffect'), false, 'XAML must not contain DropShadowEffect');
    assert.equal(xaml.includes('BlurEffect'), false, 'XAML must not contain BlurEffect');
  }

  const allXamlNames = new Set(
    [...mainXaml.matchAll(/x:Name="([^"]+)"/g), ...overlayXaml.matchAll(/x:Name="([^"]+)"/g)].map((m) => m[1])
  );
  const findNames = [...guiPsm1.matchAll(/FindName\('([^']+)'\)/g)].map((m) => m[1]);
  assert.ok(findNames.length >= 25);
  for (const name of findNames) {
    assert.equal(allXamlNames.has(name), true, `FindName('${name}') not found in XAML`);
  }

  const webcamPsm1 = fs.readFileSync(path.join(root, 'Core/WebcamEngine.psm1'), 'utf8');
  assert.equal(webcamPsm1.includes('function Render-'), false, 'Use approved verb Update- instead of Render-');
  assert.equal(guiPsm1.includes('function Draw-'), false, 'Use approved verb Update- instead of Draw-');
});

