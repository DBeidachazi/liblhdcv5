# liblhdcv5

Linux shared library and Arch packaging for the AOSP LHDC v5 Bluetooth encoder.
The public C interface is `lhdcv5BT.h`. The encoder processes one 5 ms block
per call and can buffer several blocks before returning a packet.

## Build and test

Use a recent stable Rust toolchain with Cargo, GNU Make and a C compiler.
Tests also need a C++ compiler, pkg-config and binutils.

```sh
make
make check
sudo make install
```

For an offline build, run `cargo fetch --locked` while connected, then pass
`CARGOFLAGS=--frozen` to each make invocation. Use `DESTDIR` to stage an
installation, `CARGO_TARGET_DIR` to relocate Cargo output or `PREFIX` to change the default /usr prefix. The library uses
SONAME `liblhdcv5.so.0`. Compile clients with `pkg-config --cflags --libs lhdcv5`.

`make check` runs the upstream Rust unit test, stages an installation under
`build/`, checks the SONAME and exported encoder symbol, links C and C++
clients and encodes stereo PCM. The upstream C wrapper shares adaptive bitrate
state across handles. Avoid simultaneous ABR sessions. Use the C wrapper for
parameter validation. Invalid arguments to the lower-level Rust FFI can abort
the calling process.

## Upstream

| Linux version | AOSP Bluetooth release | Commit |
| --- | --- | --- |
| 0.1.0–0.1.1 | android-17.0.0_r1 | c77db469de80f86660bc053bec4dee0c5d4b947c |
| 0.2–0.2.1 | android-17.0.0_r2 | 7b79fed755a8431b61c86e899833e188a9999aba |

From 0.2, `aosp/` mirrors the complete
[upstream codec directory](https://android.googlesource.com/platform/packages/modules/Bluetooth/+/android-17.0.0_r2/system/audio/codecs/lhdcv5/).
The root Cargo manifest builds its Rust library as a static archive.
Make generates C/C++ guards and a strict C prototype in build/include.
All Linux-specific changes stay outside the snapshot.

Track Android release tags. On update, compare the upstream Cargo manifest
with the root dependencies, refresh the root lockfile if needed, and verify
`git rev-parse HEAD:aosp` against the upstream codec tree ID. Update the CI
tree ID and version table together. After fetching the dependencies, run
`python3 tools/notices.py` and review the files under `licenses/`.
Use `--target aarch64-unknown-linux-gnu` or another Rust target triple to
check another platform. The default is x86_64-unknown-linux-gnu.

## Arch packaging

The recipe uses a Git tag and a BLAKE2 checksum of its Git archive.
Use PKGBUILD and .SRCINFO from the packaging commit after the source tag.
Tag the tested source commit before updating the packaging metadata.
Keep the checksum in a subsequent commit to avoid a circular dependency.
If you apply a patch or rebase, recompute the checksum for your actual tag.

```sh
git archive --format=tar v0.2.1 | b2sum
# Update pkgver, pkgrel and b2sums in PKGBUILD.
makepkg --printsrcinfo > .SRCINFO
makepkg --verifysource
makepkg -s
namcap PKGBUILD liblhdcv5-[0-9]*.pkg.tar.zst
```

## Licensing

The encoder comes from public AOSP sources under Apache-2.0, with KissFFT
under BSD-3-Clause. No proprietary Savitech binary library is bundled.
See LICENSE-APACHE and the files in licenses/ for notices, including the
selected licenses of Linux Rust dependencies and build tools.

Apache-2.0 includes a limited patent grant from contributors. Distribution
and use of LHDC may involve other patent rights. Users and distributors
should assess any licensing requirements applicable to their use.
