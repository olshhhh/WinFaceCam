Set-StrictMode -Version Latest

$script:FilterKernelSource = @'
using System;

namespace FaceCam
{
    public static class PixelFilterEngine
    {
        public static void ApplyFilter(byte[] buffer, int width, int height, string filterId, bool mirror, double timeSec)
        {
            if (buffer == null || buffer.Length < width * height * 3) return;
            int stride = width * 3;

            if (mirror)
            {
                int half = width / 2;
                for (int y = 0; y < height; y++)
                {
                    int row = y * stride;
                    for (int x = 0; x < half; x++)
                    {
                        int left = row + x * 3;
                        int right = row + (width - 1 - x) * 3;
                        byte tb = buffer[left];
                        byte tg = buffer[left + 1];
                        byte tr = buffer[left + 2];

                        buffer[left]     = buffer[right];
                        buffer[left + 1] = buffer[right + 1];
                        buffer[left + 2] = buffer[right + 2];

                        buffer[right]     = tb;
                        buffer[right + 1] = tg;
                        buffer[right + 2] = tr;
                    }
                }
            }

            if (string.IsNullOrEmpty(filterId) || filterId == "Normal") return;

            if (filterId == "Pixel")
            {
                int block = Math.Max(6, Math.Min(width, height) / 36);
                for (int by = 0; by < height; by += block)
                {
                    for (int bx = 0; bx < width; bx += block)
                    {
                        int sy = Math.Min(height - 1, by + block / 2);
                        int sx = Math.Min(width - 1, bx + block / 2);
                        int sIdx = sy * stride + sx * 3;
                        byte cb = buffer[sIdx];
                        byte cg = buffer[sIdx + 1];
                        byte cr = buffer[sIdx + 2];

                        int maxY = Math.Min(height, by + block);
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
                byte[] copy = new byte[width * height * 3];
                Buffer.BlockCopy(buffer, 0, copy, 0, copy.Length);
                for (int y = 1; y < height - 1; y++)
                {
                    int row = y * stride;
                    for (int x = 1; x < width - 1; x++)
                    {
                        int idx = row + x * 3;
                        int right = idx + 3;
                        int down = idx + stride;

                        int lumC = (copy[idx] + copy[idx + 1] + copy[idx + 2]) / 3;
                        int lumR = (copy[right] + copy[right + 1] + copy[right + 2]) / 3;
                        int lumD = (copy[down] + copy[down + 1] + copy[down + 2]) / 3;

                        int edge = Math.Min(255, (Math.Abs(lumC - lumR) + Math.Abs(lumC - lumD)) * 4);
                        buffer[idx]     = (byte)Math.Min(255, edge);
                        buffer[idx + 1] = (byte)Math.Min(255, (edge * 3) / 4);
                        buffer[idx + 2] = (byte)Math.Min(255, edge / 4);
                    }
                }
                return;
            }

            int vhsShift = (int)(Math.Sin(timeSec * 8.0) * 3.0) + 4;
            for (int y = 0; y < height; y++)
            {
                int row = y * stride;
                bool scanDark = (filterId == "VHS") && (y % 4 == 0);
                for (int x = 0; x < width; x++)
                {
                    int idx = row + x * 3;
                    byte b = buffer[idx];
                    byte g = buffer[idx + 1];
                    byte r = buffer[idx + 2];

                    if (filterId == "Comic")
                    {
                        r = (byte)((r / 64) * 85);
                        g = (byte)((g / 64) * 85);
                        b = (byte)((b / 64) * 85);
                    }
                    else if (filterId == "Thermal")
                    {
                        int lum = (r * 30 + g * 59 + b * 11) / 100;
                        if (lum < 64)
                        {
                            r = 10; g = (byte)(lum * 2); b = (byte)(120 + lum * 2);
                        }
                        else if (lum < 140)
                        {
                            r = (byte)((lum - 64) * 3); g = (byte)(220 - (lum - 64)); b = 40;
                        }
                        else
                        {
                            r = 255; g = (byte)Math.Min(255, 110 + (lum - 140)); b = (byte)Math.Min(255, (lum - 140) * 2);
                        }
                    }
                    else if (filterId == "Noir")
                    {
                        int lum = (r * 30 + g * 59 + b * 11) / 100;
                        int contrast = Math.Max(0, Math.Min(255, ((lum - 128) * 14) / 10 + 128));
                        r = (byte)contrast; g = (byte)contrast; b = (byte)contrast;
                    }
                    else if (filterId == "Warm")
                    {
                        r = (byte)Math.Min(255, r + 28);
                        g = (byte)Math.Min(255, g + 12);
                        b = (byte)Math.Max(0, b - 18);
                    }
                    else if (filterId == "VHS")
                    {
                        int sx = Math.Min(width - 1, x + vhsShift);
                        int rIdx = row + sx * 3 + 2;
                        r = buffer[rIdx];
                        if (scanDark)
                        {
                            r = (byte)(r * 7 / 10);
                            g = (byte)(g * 7 / 10);
                            b = (byte)(b * 7 / 10);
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
