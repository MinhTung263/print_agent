#!/usr/bin/env python3
"""Tạo bộ manifest winget (3 tệp YAML) cho Trạm in EasyPOS từ update.json của bản phát hành.

    make_manifests.py <update.json> <thư mục ra> [owner/repo]

Lần ĐẦU: gửi bộ tệp này vào https://github.com/microsoft/winget-pkgs
(`manifests/e/EasyPOS/PrintAgent/<version>/`) bằng Pull Request, hoặc dùng `wingetcreate submit`.
Các bản sau CI tự cập nhật bằng `wingetcreate update` (xem job `winget` trong ci.yml).
"""
import json
import sys
from pathlib import Path

PKG = "EasyPOS.PrintAgent"
SCHEMA = "1.6.0"
# AppId của Inno Setup (easypos_print_agent.iss) + "_is1": winget dùng để nhận ra bản đã cài.
PRODUCT_CODE = "{21F79CC9-B4BB-4EDC-A13A-C4D62A4A844C}_is1"


def main(argv: list[str]) -> int:
    if len(argv) not in (3, 4):
        print(__doc__)
        return 64
    data = json.loads(Path(argv[1]).read_text(encoding="utf-8"))
    out = Path(argv[2])
    repo = argv[3] if len(argv) == 4 else "MinhTung263/print_agent"
    v = data["version"]
    win = data["windows"]
    out.mkdir(parents=True, exist_ok=True)
    header = lambda kind: (  # noqa: E731
        f"# yaml-language-server: $schema=https://aka.ms/winget-manifest.{kind}.{SCHEMA}.schema.json\n"
    )
    (out / f"{PKG}.yaml").write_text(
        header("version")
        + f"PackageIdentifier: {PKG}\nPackageVersion: {v}\nDefaultLocale: vi-VN\n"
        + f"ManifestType: version\nManifestVersion: {SCHEMA}\n",
        encoding="utf-8",
    )
    (out / f"{PKG}.installer.yaml").write_text(
        header("installer")
        + f"PackageIdentifier: {PKG}\nPackageVersion: {v}\n"
        + "InstallerType: inno\nScope: machine\nUpgradeBehavior: install\n"
        + "MinimumOSVersion: 10.0.0.0\nInstallModes:\n- interactive\n- silent\n- silentWithProgress\n"
        + "Installers:\n- Architecture: x64\n"
        + f"  InstallerUrl: {win['url']}\n  InstallerSha256: {win['sha256'].upper()}\n"
        + f"  ProductCode: '{PRODUCT_CODE}'\n"
        + f"ManifestType: installer\nManifestVersion: {SCHEMA}\n",
        encoding="utf-8",
    )
    (out / f"{PKG}.locale.vi-VN.yaml").write_text(
        header("defaultLocale")
        + f"PackageIdentifier: {PKG}\nPackageVersion: {v}\nPackageLocale: vi-VN\n"
        + "Publisher: EasyPOS\nPublisherUrl: https://easypos.vn\n"
        + "PackageName: Trạm in EasyPOS\nPackageUrl: https://github.com/" + repo + "\n"
        + "License: Proprietary\nShortDescription: Trạm in EasyPOS (Agent) - nhận lệnh in từ EasyPOS và in ra máy in của quán.\n"
        + "Description: Cài một lần trên máy tính nối với máy in. Agent nhận lệnh in từ các máy bán hàng, in ra máy in USB hoặc máy in mạng và tự cập nhật.\n"
        + "Tags:\n- easypos\n- printer\n- pos\n- receipt\n"
        + f"ManifestType: defaultLocale\nManifestVersion: {SCHEMA}\n",
        encoding="utf-8",
    )
    print(f"Đã ghi 3 tệp manifest {PKG} {v} vào {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
