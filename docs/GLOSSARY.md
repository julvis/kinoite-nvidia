# Sealed Kinoite

Julvis' custom Fedora Kinoite 45 image line for an Nvidia RTX A1000 workstation: three chained build stages ending in a shim-free, Secure Boot-sealed OS.

## Language

### Build chain

**Stage**:
One of the three chained repos/images (nvidia → extras → sealed). Each Stage builds `FROM` its parent's published image.
_Avoid_: layer, tier, phase (phases are plan-time work packages, not artifacts)

**Layering**:
Adding packages to an image at build time via `dnf install` inside a Containerfile.
_Avoid_: rpm-ostree install (deprecated in this flow), "just installing"

**Sealing**:
Producing the repo-3 image in which GRUB, kernel, and modules are signed with the **db key** and shim is removed.
_Avoid_: signing alone (cosign also signs, but that's **attestation**)

**Digest gate**:
Rebuild trigger in repos 2/3 that compares the parent image's manifest digest against the last build and skips when unchanged.
_Avoid_: cache check

### Secure Boot

**db key**:
The single user-generated keypair whose certificate lives in the firmware **db** and signs all boot artifacts.
_Avoid_: MOK key, signing key (ambiguous), platform key (means **PK**, which we deliberately don't touch)

**db**:
The UEFI signature database the firmware checks boot binaries against; we add our **db key** cert to it and keep Microsoft's entries.
_Avoid_: allowlist, keyring (kernel-side concept)

**MOK**:
Machine Owner Key — the shim-mediated keyring for extra trust; used nowhere in this design except the contingency fallback (ADR 0004).
_Avoid_: generic synonym for **db key**

**Enrollment**:
The one-time manual act of putting the **db key** certificate into firmware **db** via BIOS custom mode.
_Avoid_: importing, registration

**.platform keyring**:
The kernel keyring fed from UEFI **db** at boot; Fedora's downstream patch lets it verify module signatures — the trick that makes MOK-free sealed modules possible.
_Avoid_: machine keyring (that's `.machine`)

**sig_enforce**:
Kernel arg (`module.sig_enforce=1`) forcing signature checks even in paths where Secure Boot state alone wouldn't.

### Nvidia

**Open module**:
Nvidia's GPL kernel-module flavor (GSP-firmware based), required flavor for the Ampere RTX A1000 here.
_Avoid_: nouveau (different, open-source reverse-engineered driver — it gets blacklisted), nvidia-open (package alias)

**akmods build**:
Running `akmods --force --kernels <v>` inside the image build so `.ko` files ship pre-built and signable.
_Avoid_: client-side build, DKMS (different mechanism)

### Updates & distribution

**Rebase / bootc switch**:
Pointing an installed system's origin at a new container image (`bootc switch ghcr.io/julvis/…`); the act of moving stock Kinoite onto a **Stage** image.
_Avoid_: upgrade (that's version-to-version within the same origin)

**Staging** (updates):
Client behavior where new deployments download and become ready but boot only after a manual reboot (`AutomaticUpdatePolicy=stage`).
_Avoid_: auto-update (implies reboot)

**Attestation**:
The cosign keypair signature over a repo-3 image digest, verified by clients before update; distinct from UEFI **Sealing**.
_Avoid_: image signing (ambiguous with **db key**)
