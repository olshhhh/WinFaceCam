Set-StrictMode -Version Latest

$script:DirectShowSource = @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
using System.Threading;

namespace FaceCam
{
    public sealed class CameraDeviceInfo
    {
        public int Index { get; set; }
        public string Name { get; set; }
    }

    [ComVisible(true), ComImport, Guid("29840822-5B84-11D0-BD3B-00A0C911CE86"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface ICreateDevEnum
    {
        [PreserveSig]
        int CreateClassEnumerator([In] ref Guid pType, [Out] out IEnumMoniker ppEnumMoniker, [In] int dwFlags);
    }

    [ComVisible(true), ComImport, Guid("55272A00-42CB-11CE-8135-00AA004BB851"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface IPropertyBag
    {
        [PreserveSig]
        int Read([In, MarshalAs(UnmanagedType.LPWStr)] string pszPropName, [Out, MarshalAs(UnmanagedType.Struct)] out object pVar, [In] IntPtr pErrorLog);
        [PreserveSig]
        int Write([In, MarshalAs(UnmanagedType.LPWStr)] string pszPropName, [In, MarshalAs(UnmanagedType.Struct)] ref object pVar);
    }

    [ComVisible(true), ComImport, Guid("56a868a9-0ad4-11ce-b03a-0020af0ba770"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface IGraphBuilder
    {
        [PreserveSig] int AddFilter([In] IBaseFilter pFilter, [In, MarshalAs(UnmanagedType.LPWStr)] string pName);
        [PreserveSig] int RemoveFilter([In] IBaseFilter pFilter);
        [PreserveSig] int EnumFilters([Out] out IntPtr ppEnum);
        [PreserveSig] int FindFilterByName([In, MarshalAs(UnmanagedType.LPWStr)] string pName, [Out] out IBaseFilter ppFilter);
        [PreserveSig] int ConnectDirect([In] IntPtr ppinOut, [In] IntPtr ppinIn, [In] IntPtr pmt);
        [PreserveSig] int Reconnect([In] IntPtr ppin);
        [PreserveSig] int Disconnect([In] IntPtr ppin);
        [PreserveSig] int SetDefaultSyncSource();
        [PreserveSig] int Connect([In] IntPtr ppinOut, [In] IntPtr ppinIn);
        [PreserveSig] int Render([In] IntPtr ppinOut);
        [PreserveSig] int RenderFile([In, MarshalAs(UnmanagedType.LPWStr)] string lpcwstrFile, [In, MarshalAs(UnmanagedType.LPWStr)] string lpcwstrPlayList);
        [PreserveSig] int AddSourceFilter([In, MarshalAs(UnmanagedType.LPWStr)] string lpcwstrFileName, [In, MarshalAs(UnmanagedType.LPWStr)] string lpcwstrFilterName, [Out] out IBaseFilter ppFilter);
        [PreserveSig] int SetLogFile(IntPtr hFile);
        [PreserveSig] int Abort();
        [PreserveSig] int ShouldOperationContinue();
    }

    [ComVisible(true), ComImport, Guid("93E5A4E0-2D50-11d2-ABFA-00A0C9C6E38D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface ICaptureGraphBuilder2
    {
        [PreserveSig] int SetFiltergraph([In] IGraphBuilder pfg);
        [PreserveSig] int GetFiltergraph([Out] out IGraphBuilder ppfg);
        [PreserveSig] int SetOutputFileName([In] ref Guid pType, [In, MarshalAs(UnmanagedType.LPWStr)] string lpstrFile, [Out] out IBaseFilter ppbf, [Out] out IntPtr ppSink);
        [PreserveSig] int FindInterface([In] IntPtr pCategory, [In] IntPtr pType, [In] IBaseFilter pbf, [In] ref Guid riid, [Out, MarshalAs(UnmanagedType.IUnknown)] out object ppint);
        [PreserveSig] int RenderStream([In] ref Guid PinCategory, [In] ref Guid MediaType, [In, MarshalAs(UnmanagedType.IUnknown)] object pSource, [In] IBaseFilter pfCompressor, [In] IBaseFilter pfRenderer);
        [PreserveSig] int ControlStream([In] IntPtr pCategory, [In] IntPtr pType, [In] IBaseFilter pFilter, [In] IntPtr pstart, [In] IntPtr pstop, [In] short wStartCookie, [In] short wStopCookie);
        [PreserveSig] int AllocCapFile([In, MarshalAs(UnmanagedType.LPWStr)] string lpstrFile, [In] long dwlSize);
        [PreserveSig] int CopyCaptureFile([In, MarshalAs(UnmanagedType.LPWStr)] string lpwstrOld, [In, MarshalAs(UnmanagedType.LPWStr)] string lpwstrNew, [In] int fAllowEscAbort, [In] IntPtr pCallback);
        [PreserveSig] int FindPin([In, MarshalAs(UnmanagedType.IUnknown)] object pSource, [In] int pindir, [In] IntPtr pCategory, [In] IntPtr pType, [In, MarshalAs(UnmanagedType.Bool)] bool fUnconnected, [In] int num, [Out] out IntPtr ppPin);
    }

    [ComVisible(true), ComImport, Guid("56a86895-0ad4-11ce-b03a-0020af0ba770"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface IBaseFilter
    {
        [PreserveSig] int GetClassID([Out] out Guid pClassID);
        [PreserveSig] int Stop();
        [PreserveSig] int Pause();
        [PreserveSig] int Run(long tStart);
        [PreserveSig] int GetState(int dwMilliSecsTimeout, [Out] out int filtState);
        [PreserveSig] int SetSyncSource([In] IntPtr pClock);
        [PreserveSig] int GetSyncSource([Out] out IntPtr pClock);
        [PreserveSig] int EnumPins([Out] out IntPtr ppEnum);
        [PreserveSig] int FindPin([In, MarshalAs(UnmanagedType.LPWStr)] string Id, [Out] out IntPtr ppPin);
        [PreserveSig] int QueryFilterInfo([Out] IntPtr pInfo);
        [PreserveSig] int JoinFilterGraph([In] IntPtr pGraph, [In, MarshalAs(UnmanagedType.LPWStr)] string pName);
        [PreserveSig] int QueryVendorInfo([Out, MarshalAs(UnmanagedType.LPWStr)] out string pVendorInfo);
    }

    [ComVisible(true), ComImport, Guid("56a868b1-0ad4-11ce-b03a-0020af0ba770"), InterfaceType(ComInterfaceType.InterfaceIsDual)]
    internal interface IMediaControl
    {
        [PreserveSig] int Run();
        [PreserveSig] int Pause();
        [PreserveSig] int Stop();
        [PreserveSig] int GetState(int msTimeout, out int pfs);
        [PreserveSig] int RenderFile(string strFilename);
        [PreserveSig] int AddSourceFilter(string strFilename, [MarshalAs(UnmanagedType.IDispatch)] out object ppUnk);
        [PreserveSig] int get_FilterCollection([MarshalAs(UnmanagedType.IDispatch)] out object ppUnk);
        [PreserveSig] int get_RegFilterCollection([MarshalAs(UnmanagedType.IDispatch)] out object ppUnk);
        [PreserveSig] int StopWhenReady();
    }

    [ComVisible(true), ComImport, Guid("6B652FFF-11FE-4fce-92AD-0266B5D7C78F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface ISampleGrabber
    {
        [PreserveSig] int SetOneShot([In, MarshalAs(UnmanagedType.Bool)] bool OneShot);
        [PreserveSig] int SetMediaType([In, MarshalAs(UnmanagedType.LPStruct)] AMMediaType pmt);
        [PreserveSig] int GetConnectedMediaType([Out, MarshalAs(UnmanagedType.LPStruct)] AMMediaType pmt);
        [PreserveSig] int SetBufferSamples([In, MarshalAs(UnmanagedType.Bool)] bool BufferThem);
        [PreserveSig] int GetCurrentBuffer(ref int pBufferSize, IntPtr pBuffer);
        [PreserveSig] int GetCurrentSample(out IntPtr ppSample);
        [PreserveSig] int SetCallback(ISampleGrabberCB pCallback, int WhichMethodToCallback);
    }

    [ComVisible(true), ComImport, Guid("0579154A-2B53-4994-B0D0-E773148EFF85"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    internal interface ISampleGrabberCB
    {
        [PreserveSig] int SampleCB(double SampleTime, IntPtr pSample);
        [PreserveSig] int BufferCB(double SampleTime, IntPtr pBuffer, int BufferLen);
    }

    [StructLayout(LayoutKind.Sequential)]
    internal class AMMediaType
    {
        public Guid majorType;
        public Guid subType;
        [MarshalAs(UnmanagedType.Bool)] public bool fixedSizeSamples = true;
        [MarshalAs(UnmanagedType.Bool)] public bool temporalCompression;
        public int sampleSize = 1;
        public Guid formatType;
        public IntPtr unkPtr;
        public int formatSize;
        public IntPtr formatPtr;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct VideoInfoHeader
    {
        public int SrcLeft, SrcTop, SrcRight, SrcBottom;
        public int DstLeft, DstTop, DstRight, DstBottom;
        public int BitRate;
        public int BitErrorRate;
        public long AvgTimePerFrame;
        public BitmapInfoHeader BmiHeader;
    }

    [StructLayout(LayoutKind.Sequential)]
    internal struct BitmapInfoHeader
    {
        public int Size;
        public int Width;
        public int Height;
        public short Planes;
        public short BitCount;
        public int Compression;
        public int ImageSize;
        public int XPelsPerMeter;
        public int YPelsPerMeter;
        public int ClrUsed;
        public int ClrImportant;
    }

    public sealed class DirectShowCapture : ISampleGrabberCB, IDisposable
    {
        private static readonly Guid CLSID_SystemDeviceEnum    = new Guid("62BE5D10-60EB-11d0-BD3B-00A0C911CE86");
        private static readonly Guid CLSID_VideoInputDeviceCat = new Guid("860BB310-5D01-11d0-BD3B-00A0C911CE86");
        private static readonly Guid CLSID_FilterGraph         = new Guid("e436ebb3-524f-11ce-9f53-0020af0ba770");
        private static readonly Guid CLSID_CaptureGraphBuilder = new Guid("BF87B6E1-8C27-11d0-B3F0-00AA003761C5");
        private static readonly Guid CLSID_SampleGrabber       = new Guid("C1F400A0-3F08-11d3-9F0B-006008039E37");
        private static readonly Guid CLSID_NullRenderer        = new Guid("C1F400A4-3F08-11d3-9F0B-006008039E37");
        private static readonly Guid MEDIATYPE_Video           = new Guid("73646976-0000-0010-8000-00AA00389B71");
        private static readonly Guid MEDIASUBTYPE_RGB24        = new Guid("e436eb7d-524f-11ce-9f53-0020af0ba770");
        private static readonly Guid FORMAT_VideoInfo          = new Guid("05589f80-c356-11ce-bf01-00aa0055595a");
        private static readonly Guid PIN_CATEGORY_CAPTURE      = new Guid("fb6c4281-0353-11d1-905f-0000c0cc16ba");

        private IGraphBuilder _graph;
        private ICaptureGraphBuilder2 _builder;
        private IMediaControl _mediaControl;
        private IBaseFilter _sourceFilter;
        private IBaseFilter _grabberFilter;
        private IBaseFilter _nullRenderer;
        private ISampleGrabber _grabber;

        private readonly object _frameLock = new object();
        private byte[] _frameBuffer;
        private int _width;
        private int _height;
        private int _stride;
        private long _frameCounter;
        private bool _running;

        public int Width { get { return _width; } }
        public int Height { get { return _height; } }
        public long FrameCounter { get { return Interlocked.Read(ref _frameCounter); } }
        public bool IsRunning { get { return _running; } }

        public static CameraDeviceInfo[] EnumerateDevices()
        {
            var list = new List<CameraDeviceInfo>();
            object devEnumObj = null;
            IEnumMoniker enumMon = null;
            try
            {
                Type t = Type.GetTypeFromCLSID(CLSID_SystemDeviceEnum);
                devEnumObj = Activator.CreateInstance(t);
                ICreateDevEnum devEnum = (ICreateDevEnum)devEnumObj;
                Guid cat = CLSID_VideoInputDeviceCat;
                int hr = devEnum.CreateClassEnumerator(ref cat, out enumMon, 0);
                if (hr != 0 || enumMon == null) return list.ToArray();

                IMoniker[] monikers = new IMoniker[1];
                int idx = 0;
                while (enumMon.Next(1, monikers, IntPtr.Zero) == 0)
                {
                    object bagObj = null;
                    try
                    {
                        Guid bagGuid = typeof(IPropertyBag).GUID;
                        monikers[0].BindToStorage(null, null, ref bagGuid, out bagObj);
                        IPropertyBag bag = (IPropertyBag)bagObj;
                        object val;
                        string name = "Camara " + idx;
                        if (bag.Read("FriendlyName", out val, IntPtr.Zero) == 0 && val != null)
                        {
                            name = val.ToString();
                        }
                        list.Add(new CameraDeviceInfo { Index = idx, Name = name });
                    }
                    catch
                    {
                        list.Add(new CameraDeviceInfo { Index = idx, Name = "Camara " + idx });
                    }
                    finally
                    {
                        if (bagObj != null) Marshal.ReleaseComObject(bagObj);
                        if (monikers[0] != null) Marshal.ReleaseComObject(monikers[0]);
                    }
                    idx++;
                }
            }
            catch
            {
            }
            finally
            {
                if (enumMon != null) Marshal.ReleaseComObject(enumMon);
                if (devEnumObj != null) Marshal.ReleaseComObject(devEnumObj);
            }
            return list.ToArray();
        }

        private static IBaseFilter BindDeviceByIndex(int targetIndex)
        {
            object devEnumObj = null;
            IEnumMoniker enumMon = null;
            try
            {
                devEnumObj = Activator.CreateInstance(Type.GetTypeFromCLSID(CLSID_SystemDeviceEnum));
                ICreateDevEnum devEnum = (ICreateDevEnum)devEnumObj;
                Guid cat = CLSID_VideoInputDeviceCat;
                if (devEnum.CreateClassEnumerator(ref cat, out enumMon, 0) != 0 || enumMon == null) return null;

                IMoniker[] monikers = new IMoniker[1];
                int idx = 0;
                while (enumMon.Next(1, monikers, IntPtr.Zero) == 0)
                {
                    try
                    {
                        if (idx == targetIndex)
                        {
                            Guid bfGuid = typeof(IBaseFilter).GUID;
                            object filterObj;
                            monikers[0].BindToObject(null, null, ref bfGuid, out filterObj);
                            return (IBaseFilter)filterObj;
                        }
                    }
                    finally
                    {
                        if (monikers[0] != null) Marshal.ReleaseComObject(monikers[0]);
                    }
                    idx++;
                }
            }
            finally
            {
                if (enumMon != null) Marshal.ReleaseComObject(enumMon);
                if (devEnumObj != null) Marshal.ReleaseComObject(devEnumObj);
            }
            return null;
        }

        public void Start(int deviceIndex)
        {
            Stop();

            _graph = (IGraphBuilder)Activator.CreateInstance(Type.GetTypeFromCLSID(CLSID_FilterGraph));
            _builder = (ICaptureGraphBuilder2)Activator.CreateInstance(Type.GetTypeFromCLSID(CLSID_CaptureGraphBuilder));
            _builder.SetFiltergraph(_graph);

            _sourceFilter = BindDeviceByIndex(deviceIndex);
            if (_sourceFilter == null)
            {
                throw new InvalidOperationException("No se encontro la camara seleccionada en DirectShow.");
            }
            _graph.AddFilter(_sourceFilter, "VideoCapture");

            _grabberFilter = (IBaseFilter)Activator.CreateInstance(Type.GetTypeFromCLSID(CLSID_SampleGrabber));
            _grabber = (ISampleGrabber)_grabberFilter;

            AMMediaType mt = new AMMediaType();
            mt.majorType = MEDIATYPE_Video;
            mt.subType = MEDIASUBTYPE_RGB24;
            mt.formatType = FORMAT_VideoInfo;
            _grabber.SetMediaType(mt);
            _grabber.SetBufferSamples(false);
            _grabber.SetOneShot(false);
            _grabber.SetCallback(this, 1);

            _graph.AddFilter(_grabberFilter, "SampleGrabber");

            _nullRenderer = (IBaseFilter)Activator.CreateInstance(Type.GetTypeFromCLSID(CLSID_NullRenderer));
            _graph.AddFilter(_nullRenderer, "NullRenderer");

            Guid cat = PIN_CATEGORY_CAPTURE;
            Guid media = MEDIATYPE_Video;
            int hr = _builder.RenderStream(ref cat, ref media, _sourceFilter, _grabberFilter, _nullRenderer);
            if (hr < 0)
            {
                throw new COMException("No se pudo conectar el flujo de video de la camara.", hr);
            }

            AMMediaType connMt = new AMMediaType();
            _grabber.GetConnectedMediaType(connMt);
            if (connMt.formatPtr != IntPtr.Zero && connMt.formatSize >= Marshal.SizeOf(typeof(VideoInfoHeader)))
            {
                VideoInfoHeader vih = (VideoInfoHeader)Marshal.PtrToStructure(connMt.formatPtr, typeof(VideoInfoHeader));
                _width = Math.Abs(vih.BmiHeader.Width);
                _height = Math.Abs(vih.BmiHeader.Height);
                _stride = ((_width * 3) + 3) & ~3;
                _frameBuffer = new byte[_stride * _height];
            }
            if (connMt.formatPtr != IntPtr.Zero) Marshal.FreeCoTaskMem(connMt.formatPtr);
            if (connMt.unkPtr != IntPtr.Zero) Marshal.Release(connMt.unkPtr);

            _mediaControl = (IMediaControl)_graph;
            _mediaControl.Run();
            _running = true;
        }

        public int SampleCB(double SampleTime, IntPtr pSample)
        {
            return 0;
        }

        public int BufferCB(double SampleTime, IntPtr pBuffer, int BufferLen)
        {
            if (!_running || pBuffer == IntPtr.Zero || _frameBuffer == null) return 0;
            int copyLen = Math.Min(BufferLen, _frameBuffer.Length);
            lock (_frameLock)
            {
                Marshal.Copy(pBuffer, _frameBuffer, 0, copyLen);
            }
            Interlocked.Increment(ref _frameCounter);
            return 0;
        }

        public bool CopyLatestFrameTopDownBgr24(byte[] destBuffer)
        {
            if (!_running || _frameBuffer == null || destBuffer == null) return false;
            int expected = _width * _height * 3;
            if (destBuffer.Length < expected) return false;

            lock (_frameLock)
            {
                int rowBytes = _width * 3;
                for (int y = 0; y < _height; y++)
                {
                    int srcRow = (_height - 1 - y) * _stride;
                    int dstRow = y * rowBytes;
                    if (srcRow + rowBytes <= _frameBuffer.Length)
                    {
                        Buffer.BlockCopy(_frameBuffer, srcRow, destBuffer, dstRow, rowBytes);
                    }
                }
            }
            return true;
        }

        public void Stop()
        {
            _running = false;
            try { if (_mediaControl != null) _mediaControl.Stop(); } catch {}
            try { if (_grabber != null) _grabber.SetCallback(null, 1); } catch {}

            if (_nullRenderer != null) { Marshal.ReleaseComObject(_nullRenderer); _nullRenderer = null; }
            if (_grabberFilter != null) { Marshal.ReleaseComObject(_grabberFilter); _grabberFilter = null; }
            if (_sourceFilter != null) { Marshal.ReleaseComObject(_sourceFilter); _sourceFilter = null; }
            _grabber = null;
            _mediaControl = null;
            if (_builder != null) { Marshal.ReleaseComObject(_builder); _builder = null; }
            if (_graph != null) { Marshal.ReleaseComObject(_graph); _graph = null; }
        }

        public void Dispose()
        {
            Stop();
        }
    }

    public static class VirtualCameraSimulator
    {
        public static void RenderFrameBgr24(byte[] buffer, int width, int height, double timeSec)
        {
            int stride = width * 3;
            int cx = width / 2 + (int)(Math.Sin(timeSec * 0.9) * (width * 0.03));
            int cy = height / 2 + (int)(Math.Cos(timeSec * 1.2) * (height * 0.02));
            int faceR = (int)(Math.Min(width, height) * 0.25);
            double blink = Math.Abs(Math.Sin(timeSec * 0.65)) < 0.08 ? 0.15 : 1.0;

            for (int y = 0; y < height; y++)
            {
                int row = y * stride;
                double ny = (double)y / height;
                byte bgR = (byte)(24 + ny * 26);
                byte bgG = (byte)(32 + ny * 38);
                byte bgB = (byte)(48 + ny * 54);

                for (int x = 0; x < width; x++)
                {
                    int idx = row + x * 3;
                    byte b = bgB;
                    byte g = bgG;
                    byte r = bgR;

                    int dx = x - cx;
                    int dy = y - cy;
                    double distSq = (dx * dx) + (dy * dy * 0.85);

                    // Shoulders
                    int sdy = y - (cy + faceR + (int)(faceR * 0.45));
                    if (sdy > -faceR * 0.35 && ((dx * dx) / (double)(faceR * faceR * 2.8) + (sdy * sdy) / (double)(faceR * faceR * 1.4)) < 1.0)
                    {
                        r = 37; g = 99; b = 235;
                    }

                    // Head
                    if (distSq <= faceR * faceR)
                    {
                        double shade = 1.0 - Math.Sqrt(distSq) / (faceR * 2.4);
                        r = (byte)Math.Min(255, (int)(242 * shade));
                        g = (byte)Math.Min(255, (int)(196 * shade));
                        b = (byte)Math.Min(255, (int)(164 * shade));

                        // Eyes
                        int eyeY = cy - (int)(faceR * 0.14);
                        int eyeOffX = (int)(faceR * 0.34);
                        int eyeR = Math.Max(4, (int)(faceR * 0.10));
                        int lx = x - (cx - eyeOffX);
                        int rx = x - (cx + eyeOffX);
                        int ey = (int)((y - eyeY) / blink);
                        if ((lx * lx + ey * ey) <= eyeR * eyeR || (rx * rx + ey * ey) <= eyeR * eyeR)
                        {
                            r = 25; g = 30; b = 42;
                        }

                        // Smile
                        int my = y - (cy + (int)(faceR * 0.28));
                        if (my > 0 && my < (int)(faceR * 0.24) && Math.Abs(dx) < (int)(faceR * 0.36))
                        {
                            double arc = (dx * dx) / (double)(faceR * 0.65);
                            if (Math.Abs(my - (faceR * 0.18 - arc)) < Math.Max(2.5, faceR * 0.04))
                            {
                                r = 168; g = 68; b = 68;
                            }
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

if (-not ([System.Management.Automation.PSTypeName]'FaceCam.DirectShowCapture').Type) {
    Add-Type -TypeDefinition $script:DirectShowSource -Language CSharp
}

function Get-FaceCamVideoDevices {
    [CmdletBinding()]
    param()

    $devices = @([FaceCam.DirectShowCapture]::EnumerateDevices())
    return $devices
}

function New-FaceCamCaptureSession {
    [CmdletBinding()]
    param()

    return [FaceCam.DirectShowCapture]::new()
}

function Render-FaceCamSimulatorFrame {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [byte[]]$Buffer,
        [Parameter(Mandatory)]
        [int]$Width,
        [Parameter(Mandatory)]
        [int]$Height,
        [Parameter(Mandatory)]
        [double]$TimeSeconds
    )

    [FaceCam.VirtualCameraSimulator]::RenderFrameBgr24($Buffer, $Width, $Height, $TimeSeconds)
}

Export-ModuleMember -Function @(
    'Get-FaceCamVideoDevices',
    'New-FaceCamCaptureSession',
    'Render-FaceCamSimulatorFrame'
)
