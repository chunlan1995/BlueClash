#!/usr/bin/env python3
"""Apply BlueClash global domain/IP upload-download guard to core/Clash.Meta."""

from __future__ import annotations

import pathlib
import sys

TRACKER_PATCHES: list[tuple[str, str]] = [
    (
        'func (tt *tcpTracker) Read(b []byte) (int, error) {\n\tn, err := tt.Conn.Read(b)',
        'func (tt *tcpTracker) Read(b []byte) (int, error) {\n\tn, err := bcTcpRead(tt, b)',
    ),
    (
        'func (tt *tcpTracker) ReadBuffer(buffer *buf.Buffer) (err error) {\n'
        '\terr = tt.Conn.ReadBuffer(buffer)\n'
        '\tdownload := int64(buffer.Len())',
        'func (tt *tcpTracker) ReadBuffer(buffer *buf.Buffer) (err error) {\n'
        '\tif r := tt.bcRule(); r != nil && r.downKbps >= 0 {\n'
        '\t\tif r.downKbps == 0 && (r.upKbps == 0 || tt.DownloadTotal.Load() > 2048) {\n'
        '\t\t\tr.addBlocked(4096, true)\n'
        '\t\t\t_ = tt.Conn.Close()\n'
        '\t\t\treturn io.EOF\n'
        '\t\t}\n'
        '\t}\n'
        '\terr = tt.Conn.ReadBuffer(buffer)\n'
        '\tdownload := int64(buffer.Len())\n'
        '\tif download > 0 {\n'
        '\t\tif r := tt.bcRule(); r != nil && r.downKbps > 0 {\n'
        '\t\t\tr.downBucket.wait(int(download))\n'
        '\t\t\tr.addBlocked(download, false)\n'
        '\t\t}\n'
        '\t}',
    ),
    (
        'func (tt *tcpTracker) UnwrapReader() (io.Reader, []N.CountFunc) {\n\treturn tt.Conn,',
        'func (tt *tcpTracker) UnwrapReader() (io.Reader, []N.CountFunc) {\n'
        '\tif r := tt.bcRule(); r != nil && r.downKbps >= 0 {\n'
        '\t\treturn bcPlainReader{tt}, nil\n'
        '\t}\n'
        '\treturn tt.Conn,',
    ),
    (
        'func (tt *tcpTracker) Write(b []byte) (int, error) {\n\tn, err := tt.Conn.Write(b)',
        'func (tt *tcpTracker) Write(b []byte) (int, error) {\n\tn, err := bcTcpWrite(tt, b)',
    ),
    (
        'func (tt *tcpTracker) WriteBuffer(buffer *buf.Buffer) (err error) {\n'
        '\tupload := int64(buffer.Len())\n'
        '\terr = tt.Conn.WriteBuffer(buffer)',
        'func (tt *tcpTracker) WriteBuffer(buffer *buf.Buffer) (err error) {\n'
        '\tupload := int64(buffer.Len())\n'
        '\tif r := tt.bcRule(); r != nil && r.upKbps >= 0 {\n'
        '\t\tif r.upKbps == 0 && (r.downKbps == 0 || tt.UploadTotal.Load()+upload > 6144) {\n'
        '\t\t\tr.addBlocked(upload, true)\n'
        '\t\t\t_ = tt.Conn.Close()\n'
        '\t\t\treturn net.ErrClosed\n'
        '\t\t}\n'
        '\t\tif r.upKbps > 0 && upload > 0 {\n'
        '\t\t\tr.upBucket.wait(int(upload))\n'
        '\t\t\tr.addBlocked(upload, false)\n'
        '\t\t}\n'
        '\t}\n'
        '\terr = tt.Conn.WriteBuffer(buffer)',
    ),
    (
        'func (tt *tcpTracker) UnwrapWriter() (io.Writer, []N.CountFunc) {\n\treturn tt.Conn,',
        'func (tt *tcpTracker) UnwrapWriter() (io.Writer, []N.CountFunc) {\n'
        '\tif r := tt.bcRule(); r != nil && r.upKbps >= 0 {\n'
        '\t\treturn bcPlainWriter{tt}, nil\n'
        '\t}\n'
        '\treturn tt.Conn,',
    ),
    (
        'func (ut *udpTracker) ReadFrom(b []byte) (int, net.Addr, error) {\n'
        '\tn, addr, err := ut.PacketConn.ReadFrom(b)',
        'func (ut *udpTracker) ReadFrom(b []byte) (int, net.Addr, error) {\n'
        '\tif r := ut.bcRule(); r != nil && r.downKbps == 0 {\n'
        '\t\tr.addBlocked(512, true)\n'
        '\t\t_ = ut.PacketConn.Close()\n'
        '\t\treturn 0, nil, io.EOF\n'
        '\t}\n'
        '\tn, addr, err := ut.PacketConn.ReadFrom(b)\n'
        '\tif n > 0 {\n'
        '\t\tif r := ut.bcRule(); r != nil && r.downKbps > 0 {\n'
        '\t\t\tr.downBucket.wait(n)\n'
        '\t\t\tr.addBlocked(int64(n), false)\n'
        '\t\t}\n'
        '\t}',
    ),
    (
        'func (ut *udpTracker) WaitReadFrom() (data []byte, put func(), addr net.Addr, err error) {\n'
        '\tdata, put, addr, err = ut.PacketConn.WaitReadFrom()',
        'func (ut *udpTracker) WaitReadFrom() (data []byte, put func(), addr net.Addr, err error) {\n'
        '\tif r := ut.bcRule(); r != nil && r.downKbps == 0 {\n'
        '\t\tr.addBlocked(512, true)\n'
        '\t\t_ = ut.PacketConn.Close()\n'
        '\t\treturn nil, nil, nil, io.EOF\n'
        '\t}\n'
        '\tdata, put, addr, err = ut.PacketConn.WaitReadFrom()\n'
        '\tif len(data) > 0 {\n'
        '\t\tif r := ut.bcRule(); r != nil && r.downKbps > 0 {\n'
        '\t\t\tr.downBucket.wait(len(data))\n'
        '\t\t\tr.addBlocked(int64(len(data)), false)\n'
        '\t\t}\n'
        '\t}',
    ),
    (
        'func (ut *udpTracker) WriteTo(b []byte, addr net.Addr) (int, error) {\n'
        '\tn, err := ut.PacketConn.WriteTo(b, addr)',
        'func (ut *udpTracker) WriteTo(b []byte, addr net.Addr) (int, error) {\n'
        '\tif r := ut.bcRule(); r != nil && r.upKbps >= 0 {\n'
        '\t\tif r.upKbps == 0 && (r.downKbps == 0 || ut.UploadTotal.Load()+int64(len(b)) > 1024 || len(b) > 512) {\n'
        '\t\t\tr.addBlocked(int64(len(b)), true)\n'
        '\t\t\treturn 0, net.ErrClosed\n'
        '\t\t}\n'
        '\t\tif r.upKbps > 0 && len(b) > 0 {\n'
        '\t\t\tr.upBucket.wait(len(b))\n'
        '\t\t\tr.addBlocked(int64(len(b)), false)\n'
        '\t\t}\n'
        '\t}\n'
        '\tn, err := ut.PacketConn.WriteTo(b, addr)',
    ),
]


def main() -> int:
    root = pathlib.Path(__file__).resolve().parent.parent
    stat_dir = root / 'core' / 'Clash.Meta' / 'tunnel' / 'statistic'
    tracker_path = stat_dir / 'tracker.go'
    guard_src = root / 'tool' / 'core_patches' / 'bc_guard.go'
    guard_dst = stat_dir / 'bc_guard.go'

    if not tracker_path.exists():
        raise FileNotFoundError(
            f'Missing {tracker_path}. Initialize submodules before applying core patches.',
        )
    guard_dst.write_text(guard_src.read_text(encoding='utf-8'), encoding='utf-8')

    content = tracker_path.read_text(encoding='utf-8')
    if 'bcTcpRead' in content:
        print('Core tracker.go already patched.')
        return 0

    for idx, (old, new) in enumerate(TRACKER_PATCHES):
        if old not in content:
            raise RuntimeError(f'tracker.go patch #{idx} anchor not found')
        content = content.replace(old, new, 1)

    tracker_path.write_text(content, encoding='utf-8')
    print(f'Applied {len(TRACKER_PATCHES)} patches to {tracker_path} and installed bc_guard.go.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
