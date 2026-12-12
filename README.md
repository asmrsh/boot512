# `boot512`

<!-- readmeter:views -->
![README](https://github.com/LIghtJUNction/gh-readmeter/releases/download/portfolio-readmeters/repo-1479896587.gif)![README views (estimated)](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Fapi.github.com%2Frepos%2FLIghtJUNction%2Fgh-readmeter%2Freleases%2Fassets%2F872180824&query=%24.download_count&label=README%20%E6%9F%A5%E7%9C%8B%E6%AC%A1%E6%95%B0%EF%BC%88%E4%BC%B0%E7%AE%97%EF%BC%89&style=flat-square&labelColor=24292f&color=087f70)
<!-- /readmeter:views -->

512-byte bare-metal x86 BIOS boot sector project & strict `0x55AA` image builder in **100% pure GAS assembly** (zero libc, zero OS dependencies in the boot sector).

## Layout

- `boot/sector.s` — 16-bit Real-Mode BIOS boot sector (loaded at `0x7C00`), writes banner to both BIOS VGA teletype (`INT 0x10`) and COM1 serial (`0x3F8`), then halts cleanly.
- `src/main.s` — Pure x86_64 `boot512` builder CLI (`asmr build` -> `build/boot512`): validates code `<= 510` bytes (rejecting overflow), zero-pads, and stamps `0x55 0xAA`.

## Build & Boot in QEMU

```sh
asmr build
bash tests/test_boot512.sh
# Or run interactively:
qemu-system-x86_64 -drive format=raw,file=build/boot512.img -nographic
```

## Documentation

[Project documentation](https://asmrsh.github.io/boot512/) is generated from the package manifest and assembly source. Run `asmr docs` to open the same reference locally.
