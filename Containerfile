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
# --nosignature: the RPM Fusion keys are not in the build image's rpmdb yet; we import
# the keys shipped inside the release packages right after, so every later dnf
# transaction is GPG-verified against them.
RUN rpm -ivh --nodeps --nosignature \
      "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_MAJOR}.noarch.rpm" \
      "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_MAJOR}.noarch.rpm" \
 && rpm --import "/usr/share/pki/rpm-gpg/RPM-GPG-KEY-rpmfusion-free-fedora-${FEDORA_MAJOR}" \
                "/usr/share/pki/rpm-gpg/RPM-GPG-KEY-rpmfusion-nonfree-fedora-${FEDORA_MAJOR}"

# --- Force the OPEN kernel module flavour ------------------------------------------
# RTX A1000 = Ampere (GA107); Turing+ GPUs use Nvidia's open (GSP) kernel modules and
# driver series >=550 (RPM Fusion ships 620). RPM Fusion's host-GPU auto-detection
# cannot run during an image build (no host devices), so pin the open flavour via macro.
# (docs/adr/0003)
RUN mkdir -p /etc/rpm \
 && printf '%%_with_kmod_nvidia_open 1\n' > /etc/rpm/macros.nvidia-kmod

# --- Driver userland + build toolchain for the pre-built kmod ----------------------
# tsflags=noscripts: akmod-nvidia's %post would call akmods-ostree-post -> akmodsbuild,
# and akmodsbuild refuses a root-writable /var (a container build is NOT the ostree
# %post sandbox). The next step runs the same flow the supported way, as akmodsbuild.
RUN dnf install -y --setopt=tsflags=noscripts \
      akmods \
      akmod-nvidia \
      xorg-x11-drv-nvidia \
      xorg-x11-drv-nvidia-libs \
      xorg-x11-drv-nvidia-cuda \
      nvidia-modprobe \
      kernel-devel-matched \
      gcc make rpm-build \
 && dnf clean all

# --- Build the .ko into the image against the image's own kernel -------------------
# Mirrors /usr/bin/akmods-ostree-post (build akmod SRPM for image kernels -> unpack the
# resulting kmod RPMs into the tree -> depmod), but invokes akmodsbuild as its
# dedicated 'akmodsbuild' user, which is what the script's root-check expects.
# Clients must NOT build at first boot — the sealed stage signs exactly these modules.
RUN set -eux; \
    getent passwd akmodsbuild >/dev/null || \
      useradd -r -d /var/cache/akmods -s /sbin/nologin akmodsbuild; \
    mkdir -p /var/cache/akmods; chown -R akmodsbuild:akmodsbuild /var/cache/akmods; \
    KVER="$(ls -1 /usr/lib/modules | grep -E '^[0-9]' | sort -V | tail -1)"; \
    SRPM="$(ls -1 /usr/src/akmods/nvidia-kmod-*.src.rpm)"; \
    install -d -o akmodsbuild -g akmodsbuild /tmp/akmodsout; \
    HOME=/var/cache/akmods runuser -u akmodsbuild -- \
      akmodsbuild --quiet --kernels "${KVER}" --outputdir /tmp/akmodsout "${SRPM}"; \
    for f in /tmp/akmodsout/*.rpm; do \
      case "$f" in *debuginfo*) continue;; esac; \
      rpm2cpio "$f" | cpio --quiet -D / -idm; \
      rpm -Uvh --nosignature --nodeps --noscripts --justdb "$f"; \
    done; \
    depmod -a "${KVER}"; \
    rm -rf /tmp/akmodsout "/tmp/akmodsbuild"*; \
    ls "/usr/lib/modules/${KVER}/extra/nvidia"

# --- Drop the build toolchain again (image stays minimal) ---------------------------
# clean_requirements_on_remove=False: plain `dnf remove` would cascade akmods ->
# akmod-nvidia -> kmod-nvidia out of the rpmdb (akmods Requires: rpm-build), leaving
# orphaned files. We keep the driver stack itself intact.
RUN dnf remove -y --setopt=clean_requirements_on_remove=False \
      kernel-devel-matched kernel-headers gcc cpp make rpm-build; \
    dnf clean all; \
    rm -rf /var/cache/akmods /var/tmp/* /run/dnf

# --- Kernel arguments ---------------------------------------------------------------
# `rpm-ostree kargs` cannot run during a container build; bootc reads kargs.d at install.
COPY --chmod=0644 osbuild/kargs.d/30-nvidia.toml /usr/lib/bootc/kargs.d/30-nvidia.toml

# --- sysusers + tmpfiles declarations (see files for rationale) ----------------------
COPY --chmod=0644 osbuild/sysusers.d/rpmfusion-akmods.conf /usr/lib/sysusers.d/rpmfusion-akmods.conf
COPY --chmod=0644 osbuild/tmpfiles.d/kinoite-nvidia.conf /usr/lib/tmpfiles.d/kinoite-nvidia.conf

# --- Hygiene + official bootc lint (fails the build on stray state) -----------------
RUN rm -rf /var/log/* /var/cache/dnf /var/lib/dnf/repos /tmp/* /run/dnf \
 && bootc container lint
