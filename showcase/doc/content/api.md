+++
title = "API"
weight = 23
[extra]
group = "Reference"
+++

Use the [DSL Catalog](@/dsl.md) to find drawing words. The [Ruby API reference](https://sumi.alef.tr/api/ruby/) lists
arguments, return values, and errors.

## Find the right reference

| Task                                   | Guide                       | Gem                                |
| -------------------------------------- | --------------------------- | ---------------------------------- |
| Run scripts or use the SVG facade      | [Usage](@/usage.md)         | `sumie`                            |
| Build and extend SVG documents         | [Documents](@/documents.md) | `sumi-graphics`                    |
| Reuse drawing code                     | [Compose](@/compose.md)     | `sumi-graphics`, `sumie`           |
| Convert, inspect, or import SVG/XML    | [Derender](@/derender.md)   | `sumi-derender`                    |
| Calculate geometry or hatch shapes     | [Geometry](@/geometry.md)   | `sumi-geometry`                    |
| Fit rulers, grids, or tiles            | [Layout](@/layout.md)       | `sumi-sundries`                    |
| Write SVG, PDF, or PNG                 | [Output](@/output.md)       | `sumi-graphics`, `sumi-sundries`   |
| Set numeric precision or run commands  | [Functions](@/functions.md) | `sumi-function`                    |

## Stability

The documented DSL, component references, and runnable examples form the public API. Internal constants, registries,
generated helpers, caches, and undocumented aliases can change without notice.

The [facade guide](@/usage.md#facade) explains the distinction between `SVG`, `SVG.`, and `SVG::` in library code.
Extensions can rely on documented `Sumi::F` methods and return values.

Pin the Sumi version when generated documents must be reproducible. Inspect the generated SVG after an upgrade.

## Component index

- [`sumie`](https://sumi.alef.tr/api/ruby/Sumi.html) provides the full toolkit, including the `SVG` facade and script runner.
- [`sumi-graphics`](https://sumi.alef.tr/api/ruby/Sumi/Graphics.html) builds SVG documents and elements.
- [`sumi-standard`](https://sumi.alef.tr/api/ruby/Sumi/Standard.html) validates SVG elements and attributes.
- [`sumi-function`](https://sumi.alef.tr/api/ruby/Sumi/Function.html) provides the `Sumi::F` methods for extensions.
- [`sumi-geometry`](https://sumi.alef.tr/api/ruby/Sumi/Geometry.html) provides immutable geometry values.
- [`sumi-derender`](https://sumi.alef.tr/api/ruby/Sumi/Derender.html) parses SVG/XML and generates Sumi source.
- [`sumi-sundries`](https://sumi.alef.tr/api/ruby/Sumi/Sundries.html) provides grids, rulers, tiles, and export tools.
- [`sumi-appendix`](https://sumi.alef.tr/api/ruby/Sumi/Appendix.html) packages the agent skill and RuboCop rules for `.sumi` files.
- [`sumi-showcase`](https://sumi.alef.tr/api/ruby/Sumi/Showcase.html) provides support code for the executable examples.

## LLM documentation

Use [llms.txt](https://sumi.alef.tr/llms.txt) for a concise site index, or
[llms-full.txt](https://sumi.alef.tr/llms-full.txt) for all guides, runnable examples, and the DSL catalog in one file.
Coding agents with local access can install the packaged skill reported by `sumi --skill`.
