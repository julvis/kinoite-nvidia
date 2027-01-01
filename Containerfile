# syntax=docker/dockerfile:1
#
# Stage 1 of the Sealed Kinoite chain: Fedora Kinoite 45 + Nvidia driver (open kernel module).
# Secure Boot is NOT addressed here — that is kinoite-sealed (stage 3).
#
# Layering uses plain `dnf install` on the bootc-era base image:
# `rpm-ostree install` is deprecated/broken inside container builds (docs/adr/0002).

ARG FEDORA_MAJOR=45
FROM quay.io/fedora/fedora-kinoite:${FEDORA_MAJOR}

ARG FEDORA_MAJOR

# --- RPM Fusion repos (free + nonfree), required for akmod-nvidia -----------------
RUN rpm -ivh --nodeps \
      "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_MAJOR}.noarch.rpm" \
      "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_MAJOR}.noarch.rpm"

# --- Force the OPEN kernel module flavour ------------------------------------------
# RTX A1000 = Ampere (GA107); Turing+ GPUs use Nvidia's open (GSP) kernel modules and
# driver series >=550 (RPM Fusion ships 620). RPM Fusion's host-GPU auto-detection
# cannot run during an image build (no host devices), so pin the open flavour via macro.
# (docs/adr/0003)
RUN mkdir -p /etc/rpm \
 && printf '%%_with_kmod_nvidia_open 1\n' > /etc/rpm/macros.nvidia-kmod

# --- Driver userland + build toolchain for the pre-built kmod ----------------------
RUN dnf install -y \
      akmod-nvidia \
      xorg-x11-drv-nvidia \
      xorg-x11-drv-nvidia-libs \
      xorg-x11-drv-nvidia-cuda \
      nvidia-modprobe \
      kernel-devel-matched \
      gcc make rpm-build \
 && dnf clean all

# --- Build the .ko into the image against the image's own kernel -------------------
# Clients must NOT build at first boot — the sealed stage signs exactly these modules.
RUN set -eux; \
    KVER="$(ls -1 /usr/lib/modules | grep -E '^[0-9]' | sort -V | tail -1)"; \
    akmods --force --kernels "${KVER}"; \
    depmod -a "${KVER}"; \
    lsmod >/dev/null 2>&1 || true; \
    test -d "/usr/lib/modules/${KVER}/extra/nvidia"

# --- Drop the build toolchain again (image stays minimal) ---------------------------
RUN dnf remove -y kernel-devel-matched gcc make rpm-build; \
    dnf clean all; \
    rm -rf /var/cache/akmods /var/tmp/*

# --- Kernel arguments ---------------------------------------------------------------
# `rpm-ostree kargs` cannot run during a container build; bootc reads kargs.d at install.
COPY --chmod=0644 osbuild/kargs.d/30-nvidia.toml /usr/lib/bootc/kargs.d/30-nvidia.toml

# --- Hygiene + official bootc lint (fails the build on stray state) -----------------
RUN rm -rf /var/log/* /var/cache/dnf/ /tmp/* \
 && bootc container lint
