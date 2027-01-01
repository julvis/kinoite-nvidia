# Release artifacts: GHCR images daily, titanoboa ISOs only on git tags

Context: the user wants both pullable images (for updates) and flashable installer ISOs (for installing the OS on a new PC), with podman chosen for image builds. Fedora official tooling doesn't yet offer a turnkey "ISO from your own container" path for remixes, and bootc-image-builder's `anaconda-iso` is currently buggy for Fedora 45 images with `ID≠fedora` (osbuild/image-builder#2704/#2866). The historical "forklift" tool is dead for this purpose.

Decision: `.github/workflows`: daily cron + on-push builds push container images (`:latest`, `:45`) only; ISOs are built by the **ublue-os/titanoboa** action exclusively on `v*` tags and attached, with digests (and cosign signature for repo 3), to the corresponding GitHub Release. Documented fallback if titanoboa proves incompatible with the bootc-era base: stock Fedora Kinoite ISO + `bootc switch ghcr.io/julvis/…` (the rebase flow), which needs zero ISO CI.

Why: tag-gated ISOs avoid ~365 ISO builds/year and give install media a stable version story; titanoboa is proven at scale by Bazzite/Bluefin/secureblue and supports install-time hooks (repo 3 embeds the public cert).

## Considered Options
- osbuild image-builder-action (`generic-iso`) — more official, fewer real-world examples for custom remixes/enrollment hooks today.
- ISO on every daily build — CI/storage churn for media nobody flashes.
- No custom ISO at all — kept as explicit fallback, not primary.
## Addendum (during implementation, Jan 2027)

titanoboa `v0.2` proved unusable on current runners (its Justfile predates `set lists`
in just >=1.60; the project's own release CI also fails). Re-pinned to `main`
(cb43b4bd, Nov 2026), which builds ISOs via the container-native ISO contract instead.
Consequence discovered there: the contract **requires shim** in the image's boot media,
so the shim-free stage-3 image ships **no ISO of its own** — the stage-2 ISO is the
installer (`bootc switch` to sealed after db-key enrollment). ADR 0004 unaffected.
