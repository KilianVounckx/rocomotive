---
name: code-comments
description: Rules for code comments. Use whenever you are about to write, add, keep or edit a comment or doc comment in code, in any language, including when refactoring or generating new code.
---

# Code comments

Comments must never explain what the code does. The code itself should say that.

## Before writing a comment

1. Improve naming first: rename variables, functions and types until their purpose is obvious.
2. If a section still needs explaining, extract it into a well-named variable or function instead.
3. Pass meaningful values as named arguments or constants rather than describing magic values in a comment.

## When a comment is allowed

Only when a piece of code is not idiomatic for a reason, and no refactor can make that reason clear. Then:

- Explain **why**, never **what**.
- Keep it under 2 lines.

## Public documentation in Roc

In `.roc` files, `##` doc comments on anything a user of the package can see (types, their variants and fields, functions, values, modules) are allowed and encouraged. They are the package's published documentation, so they may say **what** something is and how to use it. Prefer a short example over a long explanation. Everything above still applies to comments on internal code.

## Examples

Bad (explains what):

```rust
// Red circle with a black border
ctx.begin_path();
ctx.arc(x, y, 100.0, 0.0, TAU)?;
```

Good (the name says it):

```rust
draw_circle(&ctx, x, y, 100.0, "red", "black")?;
```

Allowed (explains why something unusual is needed):

```rust
// Safari drops the first frame after resize, so draw twice.
draw(&ctx);
draw(&ctx);
```
