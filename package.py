"""Build the installable Pocket Row addon from the files declared in its TOC."""

from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile


def main():
    root = Path(__file__).resolve().parent
    addon = root / "PocketRow"
    toc = addon / "PocketRow.toc"
    lines = toc.read_text(encoding="utf-8-sig").splitlines()
    version = next(line.split(":", 1)[1].strip() for line in lines if line.startswith("## Version:"))
    modules = [line.strip() for line in lines if line.strip() and not line.startswith("#")]
    target = root / "dist" / f"PocketRow-{version}.zip"
    target.parent.mkdir(exist_ok=True)
    with ZipFile(target, "w", compression=ZIP_DEFLATED) as archive:
        archive.write(toc, f"PocketRow/{toc.name}")
        for module in modules:
            archive.write(addon / module, f"PocketRow/{module}")
        archive.write(root / "LICENSE", "PocketRow/LICENSE")
    print(target)


if __name__ == "__main__":
    main()
