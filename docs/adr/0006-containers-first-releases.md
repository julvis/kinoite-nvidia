# Containers-first releases: no custom installer ISO

Releases of every stage ship GHCR images + digests (+cosign on stage 3) on git tags; installation uses the **official Fedora Kinoite 45 ISO** followed by `bootc switch ghcr.io/julvis/<stage>:45`.

## Considered Options
- titanoboa `v0.2` (original plan, ADR-era) — shipped broken against current runners: its Justfile's `which()` call requires `set lists` under just >=1.60, and the project's own release CI was failing.
- titanoboa `main` (rewritten around the container-native ISO contract) — still a dead end for us: the contract requires Anaconda + `/boot/efi` payload layout in an installer container that no vendor publishes for Kinoite 45, and shim in boot media, which stage 3 deliberately removes.
- osbuild `image-builder-action` `bootc-generic-iso` — functional tool, but needs us to first build and maintain a full live-installer companion image per stage; disproportionate for the benefit (a ~2-command shortcut over the documented rebase flow).

## Consequences
- Custom ISOs move to an optional future phase, explicitly unblocked only by demand.
- All INSTALL guides lead with stock-ISO + `bootc switch` (a first-class, Fedora-supported flow, not a fallback).
