using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Threading;
using System.Threading.Tasks;

namespace Contyer.CLI
{
    public sealed class VideoPipe : IDisposable
    {
        private readonly Process _process;
        private readonly Stream _stdin;
        private readonly List<string> _stderrLines = new();
        private readonly object _stderrLock = new();
        private int _disposed;

        public VideoPipe(string outputPath, int width, int height, int fps, string? audioPath = null)
        {
            var psi = new ProcessStartInfo
            {
                FileName = "ffmpeg",
                RedirectStandardInput = true,
                RedirectStandardError = true,
                UseShellExecute = false,
                CreateNoWindow = true
            };

            var args = new List<string>
            {
                "-y",
                "-f", "rawvideo",
                "-pixel_format", "bgra",
                "-video_size", $"{width}x{height}",
                "-framerate", fps.ToString(),
                "-i", "pipe:0"
            };

            if (!string.IsNullOrEmpty(audioPath))
            {
                args.Add("-i");
                args.Add(audioPath);
                args.Add("-map");
                args.Add("0:v:0");
                args.Add("-map");
                args.Add("1:a:0");
                args.Add("-c:a");
                args.Add("aac");
                args.Add("-shortest");
            }

            args.Add("-c:v");
            args.Add("libx264");
            args.Add("-preset");
            args.Add("ultrafast");
            args.Add("-crf");
            args.Add("23");
            args.Add("-pix_fmt");
            args.Add("yuv420p");
            args.Add(outputPath);

            foreach (var a in args)
                psi.ArgumentList.Add(a);

            _process = new Process { StartInfo = psi };

            // Drain stderr asynchronously via event callbacks so pipe buffers never deadlock.
            _process.ErrorDataReceived += (_, e) =>
            {
                if (e.Data != null)
                {
                    lock (_stderrLock)
                    {
                        _stderrLines.Add(e.Data);
                    }
                }
            };

            _process.Start();

            _stdin = _process.StandardInput.BaseStream;

            _process.BeginErrorReadLine();
        }

        public async Task WriteFrameAsync(byte[] frame, int byteCount, CancellationToken ct = default)
        {
            await _stdin.WriteAsync(frame, 0, byteCount, ct);
        }

        public async Task WriteFrameAsync(byte[] frame, CancellationToken ct = default)
        {
            await _stdin.WriteAsync(frame, 0, frame.Length, ct);
        }

        public async Task FlushAsync(CancellationToken ct = default)
        {
            await _stdin.FlushAsync(ct);
        }

        public string GetStderr()
        {
            lock (_stderrLock)
            {
                return string.Join(Environment.NewLine, _stderrLines);
            }
        }

        public void Close()
        {
            if (Interlocked.Exchange(ref _disposed, 1) == 1)
            {
                return;
            }

            // Flush and close stdin to signal EOF to ffmpeg.
            try
            {
                _stdin.Flush();
            }
            catch { }
            try
            {
                _stdin.Close();
            }
            catch { }

            // Wait for ffmpeg to finish, with a timeout, then unconditionally.
            bool exited = _process.WaitForExit(30000);
            if (!exited)
            {
                try
                {
                    _process.Kill();
                }
                catch { }
                _process.WaitForExit();
            }

            if (_process.ExitCode != 0)
            {
                throw new InvalidOperationException(
                    $"ffmpeg exited with code {_process.ExitCode}.{Environment.NewLine}{GetStderr()}");
            }
        }

        public void Dispose()
        {
            if (Interlocked.Exchange(ref _disposed, 1) == 1)
            {
                return;
            }

            try
            {
                if (!_process.HasExited)
                {
                    try
                    {
                        _stdin.Close();
                    }
                    catch { }
                    try
                    {
                        _process.Kill();
                    }
                    catch { }
                }
            }
            catch { }

            try
            {
                _process.Dispose();
            }
            catch { }
        }
    }
}
