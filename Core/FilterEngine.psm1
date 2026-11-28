Set-StrictMode -Version Latest

$script:FilterKernelSource = @'
using System;

namespace FaceCam
{
    public static class PixelFilterEngine
    {
        private static byte[] _neonScratch;

        public static void ApplyFilter(byte[] buffer, int width, int height, string filterId, bool mirror, double timeSec)
        {
            if (buffer == null || buffer.Length < width * height * 3) return;
            int stride = width * 3;

            if (mirror)
            {
                int half = width >> 1;
                for (int y = 0; y < height; y++)
                {
                    int row = y * stride;
                    int left = row;
                    int right = row + (width - 1) * 3;
                    for (int x = 0; x < half; x++)
                    {
                        byte tb = buffer[left];
                        byte tg = buffer[left + 1];
                        byte tr = buffer[left + 2];

                        buffer[left]     = buffer[right];
                        buffer[left + 1] = buffer[right + 1];
                        buffer[left + 2] = buffer[right + 2];

                        buffer[right]     = tb;
                        buffer[right + 1] = tg;
                        buffer[right + 2] = tr;

                        left += 3;
                        right -= 3;
                    }
                }
            }

            if (string.IsNullOrEmpty(filterId) || filterId == "Normal") return;

            if (filterId == "Pixel")
            {
                int block = Math.Max(6, Math.Min(width, height) / 32);
                for (int by = 0; by < height; by += block)
                {
                    int sy = Math.Min(height - 1, by + (block >> 1));
                    int maxY = Math.Min(height, by + block);
                    for (int bx = 0; bx < width; bx += block)
                    {
                        int sx = Math.Min(width - 1, bx + (block >> 1));
                        int sIdx = sy * stride + sx * 3;
                        byte cb = buffer[sIdx];
                        byte cg = buffer[sIdx + 1];
                        byte cr = buffer[sIdx + 2];

                        int maxX = Math.Min(width, bx + block);
                        for (int y = by; y < maxY; y++)
                        {
                            int row = y * stride;
                            for (int x = bx; x < maxX; x++)
                            {
                                int idx = row + x * 3;
                                buffer[idx]     = cb;
                                buffer[idx + 1] = cg;
                                buffer[idx + 2] = cr;
                            }
                        }
                    }
                }
                return;
            }

            if (filterId == "Neon")
            {
                int totalLen = width * height * 3;
                if (_neonScratch == null || _neonScratch.Length < totalLen)
                {
                    _neonScratch = new byte[totalLen];
                }
                Buffer.BlockCopy(buffer, 0, _neonScratch, 0, totalLen);
                for (int y = 1; y < height - 1; y++)
                {
                    int row = y * stride;
                    for (int x = 1; x < width - 1; x++)
                    {
                        int idx = row + x * 3;
                        int right = idx + 3;
                        int down = idx + stride;

                        int lumC = (_neonScratch[idx] + _neonScratch[idx + 1] + _neonScratch[idx + 2]) / 3;
                        int lumR = (_neonScratch[right] + _neonScratch[right + 1] + _neonScratch[right + 2]) / 3;
                        int lumD = (_neonScratch[down] + _neonScratch[down + 1] + _neonScratch[down + 2]) / 3;

                        int edge = (Math.Abs(lumC - lumR) + Math.Abs(lumC - lumD)) << 2;
                        if (edge > 255) edge = 255;
                        buffer[idx]     = (byte)edge;
                        buffer[idx + 1] = (byte)((edge * 3) >> 2);
                        buffer[idx + 2] = (byte)(edge >> 2);
                    }
                }
                return;
            }

            int vhsShift = (int)(Math.Sin(timeSec * 8.0) * 3.0) + 4;
            for (int y = 0; y < height; y++)
            {
                int row = y * stride;
                bool scanDark = (filterId == "VHS") && ((y & 3) == 0);
                for (int x = 0; x < width; x++)
                {
                    int idx = row + x * 3;
                    byte b = buffer[idx];
                    byte g = buffer[idx + 1];
                    byte r = buffer[idx + 2];

                    if (filterId == "Comic")
                    {
                        r = (byte)((r >> 6) * 85);
                        g = (byte)((g >> 6) * 85);
                        b = (byte)((b >> 6) * 85);
                    }
                    else if (filterId == "Thermal")
                    {
                        int lum = (r * 30 + g * 59 + b * 11) / 100;
                        if (lum < 64)
                        {
                            r = 10; g = (byte)(lum << 1); b = (byte)(120 + (lum << 1));
                        }
                        else if (lum < 140)
                        {
                            r = (byte)((lum - 64) * 3); g = (byte)(220 - (lum - 64)); b = 40;
                        }
                        else
                        {
                            r = 255; g = (byte)Math.Min(255, 110 + (lum - 140)); b = (byte)Math.Min(255, (lum - 140) << 1);
                        }
                    }
                    else if (filterId == "Noir")
                    {
                        int lum = (r * 30 + g * 59 + b * 11) / 100;
                        int contrast = ((lum - 128) * 14) / 10 + 128;
                        if (contrast < 0) contrast = 0;
                        if (contrast > 255) contrast = 255;
                        r = (byte)contrast; g = (byte)contrast; b = (byte)contrast;
                    }
                    else if (filterId == "Warm")
                    {
                        int nr = r + 28; if (nr > 255) nr = 255;
                        int ng = g + 12; if (ng > 255) ng = 255;
                        int nb = b - 18; if (nb < 0) nb = 0;
                        r = (byte)nr; g = (byte)ng; b = (byte)nb;
                    }
                    else if (filterId == "VHS")
                    {
                        int sx = x + vhsShift;
                        if (sx >= width) sx = width - 1;
                        r = buffer[row + sx * 3 + 2];
                        if (scanDark)
                        {
                            r = (byte)((r * 7) / 10);
                            g = (byte)((g * 7) / 10);
                            b = (byte)((b * 7) / 10);
                        }
                    }

                    buffer[idx]     = b;
                    buffer[idx + 1] = g;
                    buffer[idx + 2] = r;
                }
            }
        }
    }
}
'@

if (-not ([System.Management.Automation.PSTypeName]'FaceCam.PixelFilterEngine').Type) {
    Add-Type -TypeDefinition $script:FilterKernelSource -Language CSharp
}

function Invoke-FaceCamPixelFilter {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [byte[]]$Buffer,
        [Parameter(Mandatory)]
        [int]$Width,
        [Parameter(Mandatory)]
        [int]$Height,
        [string]$FilterId = 'Normal',
        [bool]$Mirror = $true,
        [double]$TimeSeconds = 0.0
    )

    [FaceCam.PixelFilterEngine]::ApplyFilter($Buffer, $Width, $Height, $FilterId, $Mirror, $TimeSeconds)
}

Export-ModuleMember -Function @(
    'Invoke-FaceCamPixelFilter'
)
