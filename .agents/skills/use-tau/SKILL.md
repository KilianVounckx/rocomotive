---
name: use-tau
description: Use whenever you are about to write an angle, a circle constant or anything involving π, in any language, including code, comments, docs and plans. Never use the `pi` constant; always use `tau`.
---

# Use tau, never pi

Write every angle in terms of tau (τ = 2π, one full turn). Never use a pi constant or the π symbol.

| Instead of            | Write               |
| --------------------- | ------------------- |
| `F64.pi` (Roc)        | `F64.tau / 2`       |
| `F64.pi / 3` (Roc)    | `F64.tau / 6`       |
| `PI` (Rust)           | `TAU / 2.0`         |
| `FRAC_PI_3` (Rust)    | `TAU / 6.0`         |
| `Math.PI` (JS)        | a `TAU` constant, defined once as `2 * Math.PI` |
| `-π` to `π` (prose)   | `-τ/2` to `τ/2`     |

## Why

A fraction of tau is the fraction of a turn: `tau / 4` is a quarter turn, where `pi / 2` hides that.
