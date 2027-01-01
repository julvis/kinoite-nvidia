# kinoite-nvidia release

Fedora Kinoite 45 + Nvidia (open kernel module) for the RTX A1000 workstation. **Stage 1 of 3** — Secure Boot sealing comes with `kinoite-sealed`; run this image with Secure Boot disabled.

## Install

From any stock Fedora Kinoite 45 install (or any system you want to convert):

```bash
sudo bootc switch ghcr.io/julvis/kinoite-nvidia:45 && sudo reboot
```

## Verify

```bash
nvidia-smi
lsmod | grep '^nvidia'
```

Full guide: https://github.com/julvis/kinoite-nvidia/blob/main/docs/INSTALL.md

## Images

`ghcr.io/julvis/kinoite-nvidia` — tags `:latest`, `:45`, and this release's version tag. Digests: see `digests.txt` attached to this release.
