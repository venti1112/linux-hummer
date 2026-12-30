#!/usr/bin/env python3
import os
import struct
import subprocess
import sys
from pathlib import Path

PAGE_SIZE = 4096

SPECS = {
    "boot": {
        "partition_name": "boot",
        "size_env": "BOOT_PARTITION_SIZE",
        "salt_env": "BOOT_SALT",
        "input": "out/Image",
        "output": "out/boot.img",
        "input_kind": "kernel",
    },
    "init_boot": {
        "partition_name": "init_boot",
        "size_env": "INIT_BOOT_PARTITION_SIZE",
        "salt_env": "INIT_BOOT_SALT",
        "input": "out/initramfs.cpio.lz4",
        "output": "out/init_boot.img",
        "input_kind": "ramdisk",
    },
}


def require_env(name):
    value = os.environ.get(name)
    if not value:
        sys.exit(f"missing environment variable: {name}")
    return value


def main():
    if len(sys.argv) != 2 or sys.argv[1] not in SPECS:
        sys.exit(f"usage: {sys.argv[0]} {{{','.join(SPECS)}}}")

    spec = SPECS[sys.argv[1]]
    workspace = Path(__file__).resolve().parents[2]
    payload = (workspace / spec["input"]).read_bytes()
    output = workspace / spec["output"]
    partition_size = require_env(spec["size_env"])
    salt = require_env(spec["salt_env"])
    avbtool = workspace / "build" / "avbtool.py"

    kernel = payload if spec["input_kind"] == "kernel" else b""
    ramdisk = payload if spec["input_kind"] == "ramdisk" else b""

    header = bytearray(PAGE_SIZE)
    header[:8] = b"ANDROID!"
    struct.pack_into("<IIII", header, 8, len(kernel), len(ramdisk), 0, 1584)
    struct.pack_into("<I", header, 40, 4)
    struct.pack_into("<I", header, 1580, 0)

    raw = bytearray(header)
    raw.extend(kernel)
    raw.extend(ramdisk)
    raw.extend(b"\0" * (-len(raw) % PAGE_SIZE))
    output.write_bytes(raw)

    subprocess.run([
        sys.executable, str(avbtool), "add_hash_footer",
        "--image", str(output),
        "--partition_size", partition_size,
        "--partition_name", spec["partition_name"],
        "--salt", salt,
        "--hash_algorithm", "sha256",
        "--algorithm", "NONE",
        "--rollback_index", "0",
        "--rollback_index_location", "0",
        "--flags", "0",
    ], check=True)


if __name__ == "__main__":
    main()
