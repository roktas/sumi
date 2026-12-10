---
name: sumi
description: Create, edit, review, and debug SVG drawings written with the Sumi Ruby DSL. Use for `.sumi` scripts, Ruby code that builds SVG with Sumi, reusable drawing modules, editor-authored SVG/XML integration through Derender, PDF or PNG export, visual regressions, or requests to express an SVG design through Sumi rather than raw XML.
---

# Sumi

Sumi is first a Ruby DSL: write idiomatic Ruby that describes SVG while preserving SVG semantics and the user's
visible intent.

## Core Contract

1. **Delegate rendering to SVG.** Before calculating any value that affects appearance, decide who owns that result. If
   SVG can express the intent and the final value depends on renderer knowledge, encode the intent in SVG and let the
   renderer resolve it. Use Ruby or `Sumi::Geometry` only for information the program genuinely must derive. Read
   [drawing.md](references/drawing.md) before adding rendering-related arithmetic.
2. **Fix the cause, not the symptom.** Treat the visible result as the acceptance criterion. Trace a mismatch through
   drawing geometry, viewport, transforms, styles, strokes, and renderer behavior. Fix the layer that owns the faulty
   contract. Do not hide it with empty margins, oversized frames, clipping, non-uniform scaling, or a one-case offset.
3. **Stay native to Sumi.** Express SVG elements and operations natively with Sumi instead of raw attribute strings
   (`transform:`, `style:`), hand-assembled straight or arc `path d:` strings, manual margin math, or boilerplate Ruby
   loops. Prefer `Translate`, `Rotate`, `Scale`, `FlipX`/`FlipY`, `css`, `square`, `Line*`/`HLine*`/`VLine*`,
   `ArcTo`/`ArcBy`, `Canvas(..., margins:)`, `Tile*`, `Duplicate*`, `Ruler`, `Grid`, `Align`, `Draw`, and `Hatch`
   where they fit. Never generate raw XML/another format and parse it back. Use Derender only when existing SVG/XML
   is a real input artifact, treating dynamic Ruby evaluation (`eval`, `*_eval`, `*_exec`) as forbidden; use
   `Include*`, `Evaluate*`, or reviewed static DSL source instead.

## Workflow

1. Determine the host and installed dependency surface: executable `.sumi` script, full-toolkit Ruby library, or a
   focused component. Read [dsl.md](references/dsl.md) for its grammar and facade boundaries.
2. Before introducing an operation, make sure that the target version documents its name, signature, required profile, and component.
   Check [catalog.md](references/catalog.md) for the offline DSL word list and tested call forms, and read [toolkit.md](references/toolkit.md)
   for gem YARD lookup paths or before replacing a Sumi helper.
   Do not infer an API from an English name or use `Element` to bypass an unknown operation.
3. Before changing a drawing, state the visible target and the properties that must remain unchanged.
   Keep these acceptance criteria through verification.
4. Read only the references needed for the operation. Use [ruby.md](references/ruby.md) for helpers, callable modules,
   document extensions, or DSL formatting. Before adding visual arithmetic, offsets, or scaling, read
   [drawing.md](references/drawing.md). Use [svg.md](references/svg.md) to find a renderer-owned mechanism.
5. Read [layout.md](references/layout.md) for repetition, tiling, alignment, rulers, grids, `Draw`, or hatching.
6. For editor-authored SVG/XML, `imus` prints Sumi source. `imus --normalize` prints normalized SVG. Both modes accept files or
   standard input. Read [derender.md](references/derender.md). For PDF/PNG output, read [output.md](references/output.md).
7. Write the smallest clear Sumi expression. Keep case-sensitive, normally lowercase-leading SVG element calls,
   capitalized Sumi operations, ordinary Ruby control flow, and SVG attributes visibly distinct. Omit optional
   parentheses from statement-like DSL calls; keep them where Ruby requires them or in compact chained expressions.
8. Use the verification boundaries in [dsl.md](references/dsl.md). Report unavailable checks rather than claiming they passed.
9. For new or visually changed drawings, render and inspect the supported contexts affected by the change.
   Compare the output against the original acceptance criteria. For size, alignment, clipping, density, or visual-regression
   evidence, read [inspection.md](references/inspection.md) before choosing a measurement tool.
   Do not require visual measurements for source-only changes with no effect on rendering.
10. Re-read the finished source for raw-XML detours, avoidable calculations, magic offsets, duplicated geometry or
    paint passes, duplicated helpers, and stale artifacts. Emit each semantic shape once by default. Collapse repeated
    draws when one SVG element can carry the required fill and stroke. Add another paint pass only when the visible
    requirement or inspection proves that separate z-order is necessary; make each pass's role evident in the source.

## References

| Need                                                                         | Read                                      |
| ---------------------------------------------------------------------------- | ----------------------------------------- |
| Choose script/library syntax, profiles, SVG elements, or Sumi DSL words      | [dsl.md](references/dsl.md)               |
| Look up every documented Sumi DSL word, context, gem owner, and call form    | [catalog.md](references/catalog.md)       |
| Choose a component and locate user, YARD, or checkout documentation          | [toolkit.md](references/toolkit.md)       |
| Structure `.sumi` and library code as idiomatic Ruby                        | [ruby.md](references/ruby.md)             |
| Apply the renderer/program ownership boundary and diagnose visual mismatches | [drawing.md](references/drawing.md)       |
| Measure SVG geometry, browser layout, or painted pixels                      | [inspection.md](references/inspection.md) |
| Find an SVG capability and its authoritative specification                   | [svg.md](references/svg.md)               |
| Choose repetition, tiling, ruler, grid, Draw, pattern, or Hatch              | [layout.md](references/layout.md)         |
| Integrate editor-authored SVG/XML through Derender                           | [derender.md](references/derender.md)     |
| Render, save, or export SVG, PDF, or PNG                                     | [output.md](references/output.md)         |
