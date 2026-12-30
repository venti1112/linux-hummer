#!/usr/bin/env python3
import tomllib
import zipfile
from pathlib import Path


def main():
    repo = Path(__file__).resolve().parent.parent
    out = repo.parent / "out"

    version = (out / "kernel-release.txt").read_text().strip("\r\n")[:32]
    (out / "system.toml").write_text(
        'id = "linux-hummer"\n'
        'name = "Arch Linux ARM"\n'
        f'version = "{version}"\n'
        'filesystem = "ext4"\n'
        'init = "/sbin/init"\n'
    )

    zip_path = out / f"skyward-linux-hummer-{version}.zip"
    zip_path.unlink(missing_ok=True)
    members = ("system.toml", "boot.img", "init_boot.img", "rootfs.img")
    with zipfile.ZipFile(
        zip_path,
        "w",
        compression=zipfile.ZIP_DEFLATED,
        compresslevel=1,
        allowZip64=True,
    ) as package:
        for name in members:
            package.write(out / name, arcname=name)

    with zipfile.ZipFile(zip_path) as package:
        assert set(members) <= set(package.namelist())
        manifest = tomllib.loads(package.read("system.toml").decode())
        assert manifest["id"] != "installed" and len(manifest["id"]) <= 32
        assert 0 < len(manifest["name"]) <= 32 and len(manifest["version"]) <= 32


if __name__ == "__main__":
    main()
