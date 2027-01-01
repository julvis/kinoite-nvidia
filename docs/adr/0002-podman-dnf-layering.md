# Plain podman builds FROM the bootc-era fedora-kinoite image, layering with `dnf install`

Context: Fedora's container story changed in the F44/F45 cycle: `quay.io/fedora/fedora-kinoite:45` is a bootc/chunkah-style image where `rpm-ostree install` in Containerfiles is deprecated (and currently broken in chunkah-based images — coreos/fedora-coreos-tracker#2213), while `quay.io/fedora-ostree-desktops/kinoite` is the legacy ostree-native line Fedora is migrating away from. uBlue's image-builder-action abstracts the build but hides it behind third-party CI.

Decision: build everything with rootful `podman build --security-opt=label=disable` in GitHub Actions, `FROM quay.io/fedora/fedora-kinoite:45`, layering packages with plain `dnf install` in the Containerfile, finishing with `bootc container lint`.

Why: zero third-party build dependency (user's explicit choice), matches the direction Fedora documents (bootc docs: "there's not generally a strong reason to use rpm-ostree inside a container build"), and keeps the Containerfiles runnable/testable locally with the user's podman 6.2.

## Considered Options
- ublue-os/image-builder-action — rejected by user (wants plain podman).
- rpm-ostree install FROM fedora-ostree-desktops/kinoite + `ostree container commit` — viable today but on the deprecated side of the ecosystem.

## Consequences
- Updates/rebase on clients use `bootc switch`/`bootc rebase` semantics.
- No `dnf -y update` inside builds (kernel/bootloader mishandled); base freshness comes from `--pull=newer` + rebuild cadence.
