import json
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


def main():
    root = Path(__file__).resolve().parent
    manifest_path = root / "pack.json"
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    sources = [manifest_path, root / "LICENSE", root / "pack.png", root / manifest["options_file"]]
    shaders = sorted((root / "shaders").rglob("*.glsl"))
    for entry in manifest["entry_points"].values():
        if root / entry not in shaders:
            raise FileNotFoundError(entry)

    destination = root / "dist" / f"VOLT-{manifest['version']}.zip"
    destination.parent.mkdir(exist_ok=True)
    with ZipFile(destination, "w", compression=ZIP_DEFLATED) as archive:
        for source in sources + shaders:
            entry = ZipInfo(source.relative_to(root).as_posix())
            archive.writestr(entry, source.read_bytes(), compress_type=ZIP_DEFLATED)
    print(destination)


if __name__ == "__main__":
    main()
