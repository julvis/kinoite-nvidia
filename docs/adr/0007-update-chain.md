# Updates: CI chains daily by digest; clients auto-stage and reboot manually; Fedora majors bump manually

Context: three chained images must stay fresh (base CVEs, driver updates), and one physical workstation should update without babysitting — while a human decides when the machine actually reboots.

Decision:
- **CI**: all repos rebuild on a daily cron and on push; repos 2/3 skip rebuild when the upstream image digest is unchanged and no repo change occurred (skopeo digest gate).
- **Client**: images ship `AutomaticUpdatePolicy=stage` + `rpm-ostreed-automatic.timer` so new deployments download and stage automatically; **no auto-reboot timer** — the user reboots when convenient (explicitly chosen).
- **Fedora major bumps (45→46, ~Apr 2027)**: a manual, documented one-variable change per repo, verified by CI + a release; no auto-tracking of `:latest` base tags (RPM Fusion/CUDA can lag a new Fedora by weeks).

Why: digest-gating keeps the chain honest without coupling failures; stage-not-reboot is the safe default for a workstation; manual major bumps avoid surprise mid-cycle breakage when new Fedora kernels/drivers aren't in RPM Fusion yet.

## Considered Options
- uupd / ublue-update agents — rejected: uBlue infra dependency (we're podman-native).
- bootc `bootc-fetch-apply-updates.timer` — can reboot unattended; user chose manual reboot.
- Zincati — still broken for ostree-container origins (origin: None).
