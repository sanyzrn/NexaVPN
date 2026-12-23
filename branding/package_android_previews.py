"""Package each signed Android ABI APK independently; never repackage APK contents."""
import hashlib
import shutil
import sys
from pathlib import Path
from zipfile import ZipFile

ABIS = ("arm64-v8a", "armeabi-v7a", "x86_64")


def package(source: Path, output: Path):
    matches = {abi: [] for abi in ABIS}
    universal_sizes = []
    for apk in sorted(source.glob("*.apk")):
        with ZipFile(apk) as archive:
            names = set(archive.namelist())
        abis = {name.split("/")[1] for name in names
                if name.startswith("lib/") and name.endswith(".so") and len(name.split("/")) == 3}
        if len(abis) > 1:
            universal_sizes.append(apk.stat().st_size)
            continue
        if len(abis) != 1 or not abis.issubset(ABIS):
            raise ValueError(f"{apk.name}: unexpected native ABIs {sorted(abis)}")
        abi = next(iter(abis))
        if not all(f"lib/{abi}/{lib}" in names for lib in ("libapp.so", "libflutter.so")):
            raise ValueError(f"{apk.name}: missing Flutter runtime for {abi}")
        matches[abi].append(apk)
    for abi, candidates in matches.items():
        if len(candidates) != 1:
            raise ValueError(f"Expected exactly one {abi} APK, got {len(candidates)}")
        apk = candidates[0]
        size = apk.stat().st_size
        if universal_sizes and size >= min(universal_sizes):
            raise ValueError(f"{abi} APK is not smaller than universal")
        dest = output / abi / f"NexaVPN-Android-{abi}.apk"
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(apk, dest)
        with dest.open("rb") as stream:
            digest = hashlib.file_digest(stream, "sha256").hexdigest()
        (dest.parent / "SHA256SUMS.txt").write_text(f"{digest}  {dest.name}\n", encoding="ascii")
        print(f"{dest.name}: {size} bytes ({size / 1_000_000:.1f} MB)")
    for size in universal_sizes:
        print(f"Universal APK excluded from upload: {size} bytes")


if __name__ == "__main__":
    package(Path(sys.argv[1]), Path(sys.argv[2]))
