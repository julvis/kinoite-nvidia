# Install guide — Stage 1: `kinoite-nvidia`

Goal: a Fedora Kinoite 45 desktop with working Nvidia drivers on the RTX A1000 PC, **Secure Boot off** at this stage.

## Prerequisites

- USB stick (≥ 8 GB) + a machine to write it
- Target PC: UEFI firmware, Nvidia RTX A1000
- **Secure Boot: disabled** in firmware setup for now (stage 3 re-enables it properly)

## Option A — flash the released ISO (recommended)

1. Download the newest `kinoite-nvidia-vX.Y.Z-x86_64.iso` from [Releases](../../releases).
2. Write it: `sudo dd if=kinoite-nvidia-*.iso of=/dev/disk-by-label-USB bs=8M status=progress oflag=sync` (or use Fedora Media Writer / Balena Etcher).
3. Boot the USB, run the (web) installer as with stock Kinoite.
4. First boot → verify (§ Verify).

## Option B — stock Fedora Kinoite ISO + switch

1. Install **stock Fedora Kinoite 45** from https://fedoraproject.org/atomic-desktops/kinoite/
2. Then rebase the running system onto our image:

   ```bash
   sudo bootc switch ghcr.io/julvis/kinoite-nvidia:45
   sudo reboot
   ```

   > New GHCR packages start **private**: make the package public once
   > (GitHub → julvis/kinoite-nvidia → Packages → *kinoite-nvidia* → Package settings →
   > *Change visibility* → Public), or log in before switching: `podman login ghcr.io -u julvis`.

## Verify

```bash
rpm-ostree status                      # Deployment from: ostree-image-signed?/unverified: ghcr.io/julvis/kinoite-nvidia:45
ls /usr/lib/modules/$(uname -r)/extra/nvidia/   # nvidia.ko(+ nvidia-modeset, nvidia-drm, nvidia-uvm)
lsmod | grep '^nvidia'
sudo dmesg | grep -i 'NVRM: loading'   # shows driver version (620.xx) — confirms OPEN module path
nvidia-smi                             # RTX A1000 visible
glxinfo | grep -i 'OpenGL renderer'    # "NVIDIA …" (install mesa-utils if missing)
cat /proc/cmdline | tr ' ' '\n' | grep -E 'nvidia|nouveau'
```

Expected failure mode: black screen after reboot → firmware had Secure Boot **on**; turn it off, reboot, this stage is unsigned-module territory by design (ADR 0004 explains the sealed stage).

## Enable automatic (staged) updates

Updates download + stage automatically; **you reboot when you want** (ADR 0007):

```bash
sudo sed -i 's/^#\?AutomaticUpdatePolicy=.*/AutomaticUpdatePolicy=stage/' /etc/rpm-ostreed.conf
sudo systemctl enable --now rpm-ostreed-automatic.timer
sudo systemctl restart rpm-ostreed
rpm-ostree status -v | grep -i automatic
```

Rollback at any time: `sudo ostree admin rollback` (or pick the previous deployment in the boot menu).

## Next stage

[kinoite-extras](https://github.com/julvis/kinoite-extras) adds qemu/libvirt/virt-manager + clamav on top of this image.
