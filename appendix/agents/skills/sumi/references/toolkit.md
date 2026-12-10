# Toolkit Routing

## Choose the Owner

| Need                                                               | Component / entry point                        | Boundary                                                                                        |
| ------------------------------------------------------------------ | ---------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| Build SVG documents and element trees                              | Graphics with `SVG(...)` and SVG element calls | Default starting point for every drawing                                                        |
| Choose paper size, canvas geometry, or root serialization metadata | `SVG.Paper`, `SVG.Canvas`, `SVG.Document`      | Keep physical size, drawing surface, and document profile independent                           |
| Validate SVG vocabulary and nesting                                | Standard                                       | Use validation instead of hand-maintained element/attribute allowlists                          |
| Calculate geometry SVG cannot supply                               | `Sumi::Geometry`                              | Use for constructed values, intersections, sweeps, and algorithmic bounds—not renderer layout   |
| Inspect circle, ellipse, or finite arc geometry                    | `Sumi::Geometry::Circle`, `Ellipse`, `Arc`    | See `layout.md` for the distinction from renderer-owned `ArcTo` and `ArcBy`                     |
| Fit rulers, grids, and reusable tile layouts                       | `Sumi::Sundries`, `SVG.Grid`                  | Choose the exact model through `layout.md`                                                      |
| Reuse supported cross-component helpers                            | `Sumi::F`                                     | Use it before adding a project-local Sumi helper. Do not treat it as a general utility library |
| Import or inspect existing SVG/XML                                 | Derender facade methods                        | Choose the source/evaluation relationship through `derender.md`                                 |
| Render SVG as PDF or PNG                                           | Sundries export / document `PDF` and `PNG`     | Choose the output boundary through `output.md`                                                  |

Before reimplementing shared behavior, check `Sumi::F` for degree trigonometry and precision, `.sumi` discovery,
generated-file I/O, argv-safe child processes, Sumi-facing names, and status output.

## In a Checkout

When a Sumi checkout is available, prefer its canonical sources:

| Need                                        | Source                                                                          |
| ------------------------------------------- | ------------------------------------------------------------------------------- |
| Machine-readable DSL inventory and examples | `showcase/doc/data/dsl.yml`                                                     |
| Task-oriented user semantics                | `showcase/doc/content/`                                                         |
| Runnable complete drawings                  | examples under `showcase/srv` that are linked from the user docs or DSL catalog |
| Exact public contracts                      | the owning component's `lib/` YARD comments                                     |
| Rendered local YARD                         | `.local/var/ruby/doc/api` after `bundle exec rake doc`                          |

## Installed Gems

Without a checkout, start with [catalog.md](catalog.md) for the offline, version-matched DSL words, contexts, gem
owners, and tested call forms. Then use the consumer's active bundle to locate the owning gem, for example
`bundle info --path sumi-graphics`.
Outside Bundler, use `gem which sumi/graphics` to locate that component's entrypoint.
Read the adjacent `lib/` sources and YARD comments for the installed contract.
Use the same Ruby and dependency environment as the drawing.
Do not assume that the latest online API exists in the installed version.

## Lookup Order

1. Read the task-relevant user guide for semantics and workflow.
2. Search [catalog.md](catalog.md) for the exact DSL word, context, owning gem, and call form.
3. Read `showcase/doc/data/dsl.yml` (in a checkout) or the rendered DSL catalog when you need a complete runnable example.
4. Read YARD for signatures, return values, and failure contracts.
5. Read MDN or the SVG specification for renderer behavior.

| Topic                         | User guide                                                                                                                                   | YARD                                                                                                                               |
| ----------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------- |
| Script and library forms      | [Introduction](https://sumi.alef.tr/start/), [Usage](https://sumi.alef.tr/usage/)                                             | [`sumie`](https://sumi.alef.tr/api/ruby/Sumi.html)                                                                                       |
| SVG documents and composition | [Documents](https://sumi.alef.tr/documents/), [Compose](https://sumi.alef.tr/compose/), [DSL Catalog](https://sumi.alef.tr/dsl/) | [`sumi-graphics`](https://sumi.alef.tr/api/ruby/Sumi/Graphics.html)                                                                      |
| Geometry                      | [Geometry](https://sumi.alef.tr/geometry/)                                                                                       | [`sumi-geometry`](https://sumi.alef.tr/api/ruby/Sumi/Geometry.html)                                                                      |
| Rulers, grids, and tiles      | [Layout](https://sumi.alef.tr/layout/)                                                                                           | [`sumi-sundries`](https://sumi.alef.tr/api/ruby/Sumi/Sundries.html)                                                                      |
| SVG, PDF, and PNG output      | [Output](https://sumi.alef.tr/output/)                                                                                           | [`sumi-graphics`](https://sumi.alef.tr/api/ruby/Sumi/Graphics.html), [`sumi-sundries`](https://sumi.alef.tr/api/ruby/Sumi/Sundries.html) |
| Shared helpers                | [Functions](https://sumi.alef.tr/functions/)                                                                                     | [`sumi-function`](https://sumi.alef.tr/api/ruby/Sumi/Function.html)                                                                      |
| SVG/XML import and round trip | [Derender](https://sumi.alef.tr/derender/)                                                                                       | [`sumi-derender`](https://sumi.alef.tr/api/ruby/Sumi/Derender.html)                                                                      |

When working in a Sumi checkout, prefer the checked-out docs and source over an installed gem's online YARD version.
