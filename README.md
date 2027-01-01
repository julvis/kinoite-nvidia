# kinoite-nvidia

**Stage 1 of 3** of the Sealed Kinoite chain — Fedora Kinoite 45 with the **Nvidia driver (open kernel module) pre-built in**, for the RTX A1000 workstation. No Secure Boot sealing at this stage (that's [kinoite-sealed](https://github.com/julvis/kinoite-sealed), stage 3); this image is used with Secure Boot **off** or with unsigned modules allowed.

| | |
|---|---|
| Image | `ghcr.io/julvis/kinoite-nvidia` |
| Tags | `:latest`, `:45` (daily builds), `:vX.Y.Z` (releases) |
| Base | `quay.io/fedora/fedora-kinoite:45` (bootc) |
| Next stage | [kinoite-extras](https://github.com/julvis/kinoite-extras) builds FROM this image |
| Installer ISOs | [Releases](https://github.com/julvis/kinoite-nvidia/releases) (built on git tags) |

## What's inside

- RPM Fusion free + nonfree repos enabled
- `akmod-nvidia` (open flavour, forced via build macro), `xorg-x11-drv-nvidia`, `-libs`, `-cuda`, `nvidia-modprobe`
- The `.ko` modules are **built during the image build** against the image's kernel (`7.3.x-fc45`), so clients never compile anything
- Kernel args: nouveau blacklisted, `nvidia-drm.modeset=1`, `nvidia-drm.fbdev=1`

## Quick start (fresh machine)

See [docs/INSTALL.md](docs/INSTALL.md). Short version:

```bash
sudo bootc switch --reboot ghcr.io/julvis/kinoite-nvidia:45
```

from a stock Fedora Kinoite 45 install — or flash a released ISO from the Releases page.

## How it builds

- `build.yml` — on push + daily at 04:17 UTC: `podman build` → push `:latest` / `:45` to GHCR
- `release.yml` — on `v*` tags: build, push, **titanoboa ISO**, GitHub Release with ISO + digests

## Fedora version bumps

One knob: `FEDORA_MAJOR` in both workflows + `ARG FEDORA_MAJOR=45` in the Containerfile.
Manual, per release (see `docs/adr/0007`).

## Known limitations of this stage

- Secure Boot must be **disabled** (modules are unsigned at this stage) — fixed by stage 3.
- Suspend/resume with Nvidia needs the `xorg-x11-drv-nvidia-power` services; intentionally not enabled here (stage-1 scope is driver presence, see `docs/adr/0003`).
- The GHCR package inherits the repo's public visibility (verified empirically), so
  clients can pull without login. If you ever make the repo/package private, every
  pulling machine needs `podman login ghcr.io -u julvis` first.

## Docs

- [Installation guide](docs/INSTALL.md)
- [Architecture decisions](docs/adr/) · [Glossary](docs/GLOSSARY.md)
