# Nvidia open kernel module, pre-built inside the image build

Context: target GPU is an Nvidia RTX A1000 (Ampere GA107, PCI 25B0 — not Ada), which requires driver ≥550 and is supported by Nvidia's *open* (GSP) kernel modules; since driver series 560 open is Nvidia's default recommendation for Turing+. On ostree/bootc images RPM Fusion's `akmod-nvidia` GPU auto-detection cannot run at build time (no host devices), and client-side building produces modules repo 3 cannot sign.

Decision: in repo 1's Containerfile, install `akmod-nvidia` + `kernel-devel-matched` with `--setopt=tsflags=noscripts`, force the open module flavor via the RPM Fusion macro (`/etc/rpm/macros.nvidia-kmod`), and build the `.ko` files at build time by invoking `akmodsbuild --kernels <image kernel>` **as the `akmodsbuild` user** — replicating RPM Fusion's own `akmods-ostree-post` flow (build → unpack kmod RPM into tree → depmod), which refuses to run as root outside an ostree `%post` sandbox. The resulting modules are baked into the image. Nouveau blacklisting and `nvidia-drm.modeset=1` set via `/usr/lib/bootc/kargs.d/`.

Why: deterministic image contents (pinned kernel ⇒ pinned modules), and repo 3 can sign exactly the `.ko` files that ship. Mirrors secureblue's approach.

## Considered Options
- `akmod-nvidia-open` package — retired/causes dependency issues per RPM Fusion maintainers; use `akmod-nvidia` + macro.
- Universal Blue's separate `akmods` builder repos — extra infra unnecessary for one GPU family.
- Client builds at first boot — incompatible with sealed signing and repeats the auto-detect problem.
