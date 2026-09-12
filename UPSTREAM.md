# Driver source

- Project: [Owl-Maintain/brlaser](https://github.com/Owl-Maintain/brlaser)
- Version: 6.2.8
- Commit: `dfca51041384471572212216b5d98b6aa8b0d61d`
- Source archive: https://codeload.github.com/Owl-Maintain/brlaser/tar.gz/dfca51041384471572212216b5d98b6aa8b0d61d
- Archive SHA-256: `5562d8dd79b40721f87ab136f6aa480c743aa06bc3a9de8ed99430e42f990cc8`
- License: GPL-2.0-or-later; see [COPYING](vendor/brlaser/COPYING).

`vendor/brlaser` contains the unmodified upstream source. The build generates
the upstream HL-1210W PPD (`br1210.ppd`) and changes only its filter executable
path to `/Library/Printers/BrotherHL1210W/filter/rastertobrlaser`.
The filter is compiled for arm64 and linked against Apple's system libraries.
There is no Linux emulation and no Swift translation of the printer protocol.

For distribution, the unsigned macOS package contains this exact upstream source,
the local build/install/packaging scripts, and the GPL license in an embedded
source archive. Local scripts and documentation are also GPL-2.0-or-later; see
`LICENSE`. The installer package version is tracked separately in `VERSION`.

The maintained fork explicitly includes the HL-1210W profile, 600 dpi and
HQ1200 modes, toner saving, and density adjustment. Its encoder retains the
64-line bands needed for reliable printing on these Brother models.
