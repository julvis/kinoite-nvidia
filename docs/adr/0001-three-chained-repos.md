# Three chained public repos: nvidia → extras → sealed

Context: julvis wants a custom Fedora Kinoite image (Nvidia RTX A1000, later extra software, later Secure Boot sealing) built and released on GitHub, in stages that are individually understandable.

Decision: three public repos on the `julvis` account — `kinoite-nvidia`, `kinoite-extras`, `kinoite-sealed` — each building a GHCR image `FROM` the previous stage's image (`ghcr.io/julvis/kinoite-{nvidia,extras,sealed}`, tags `:latest`/`:45`).

Why: chaining makes each repo a small, readable delta over a real, pullable parent; the stage boundaries match the user's three milestones, and repo 1/2 remain useful standalone.

## Considered Options
- Independent repos each FROM Fedora base — rejected: duplicated layering definitions, no stage semantics, signing fix-ups would have to be repeated everywhere.
- Monorepo with build stages — rejected by user explicitly (requested multiple repos for comprehensibility).
