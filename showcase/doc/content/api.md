+++
title = "API"
weight = 23
[extra]
group = "Reference"
+++

Use the task guides for the workflow and the component reference for exact arguments, return values, and failures.
Sumi is released as focused gems, so consumers can depend only on the layers they need.

## Find the right reference

| Task                                                     | Guide                       | Component                                                                                                                             |
| -------------------------------------------------------- | --------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| Use scripts, the SVG facade, or trusted source execution | [Usage](@/usage.md)         | [`sumie`](https://sumi.alef.tr/api/ruby/)                                                                                        |
| Construct, profile, and extend SVG documents             | [Documents](@/documents.md) | [`sumi-graphics`](https://sumi.alef.tr/api/ruby/)                                                                      |
| Compose reusable drawing code                            | [Compose](@/compose.md)     | [`sumi-graphics`](https://sumi.alef.tr/api/ruby/) and [`sumie`](https://sumi.alef.tr/api/ruby/)                   |
| Convert, inspect, or import SVG/XML                      | [Derender](@/derender.md)   | [`sumi-derender`](https://sumi.alef.tr/api/ruby/)                                                                      |
| Calculate geometry or hatch shapes                       | [Geometry](@/geometry.md)   | [`sumi-geometry`](https://sumi.alef.tr/api/ruby/)                                                                      |
| Fit rulers, grids, and tiles                             | [Layout](@/layout.md)       | [`sumi-sundries`](https://sumi.alef.tr/api/ruby/)                                                                      |
| Render or write SVG, PDF, and PNG                        | [Output](@/output.md)       | [`sumi-graphics`](https://sumi.alef.tr/api/ruby/) and [`sumi-sundries`](https://sumi.alef.tr/api/ruby/) |
| Reuse precision, discovery, shell, or status behavior    | [Functions](@/functions.md) | [`sumi-function`](https://sumi.alef.tr/api/ruby/)                                                                      |

The executable [DSL Catalog](@/dsl.md) is the canonical inventory of drawing words. It complements the YARD component
references instead of repeating them. In the full toolkit, capitalized SVG-domain operations live on the `SVG` facade.
Types live beneath `SVG::`. Focused component references retain their conventional lowercase APIs.

## Stability

The documented DSL, component references, and runnable examples form the public API. Internal constants, registries,
generated helpers, caches, and undocumented aliases can change without notice.

Use `SVG` for library documents, capitalized methods on the `SVG` facade for operations, and `SVG::` names for
types. Advanced extensions can also rely on documented `Sumi::F` methods and their public return values.

Pin the Sumi version when generated documents must be reproducible. Inspect the generated SVG after an upgrade.

## Component index

- [`sumie`](https://sumi.alef.tr/api/ruby/): the `SVG` facade, promoted script operations, execution, and the
  complete toolkit.
- [`sumi-graphics`](https://sumi.alef.tr/api/ruby/): SVG documents, elements, and the drawing DSL.
- [`sumi-standard`](https://sumi.alef.tr/api/ruby/): SVG element and attribute validation.
- [`sumi-function`](https://sumi.alef.tr/api/ruby/): the supported `Sumi::F` extension toolbox and its
  returned values.
- [`sumi-geometry`](https://sumi.alef.tr/api/ruby/): immutable geometry values and operations.
- [`sumi-derender`](https://sumi.alef.tr/api/ruby/): SVG/XML parsing and Sumi source generation.
- [`sumi-sundries`](https://sumi.alef.tr/api/ruby/): grids, rulers, tiles, and export tools.
- [`sumi-showcase`](https://sumi.alef.tr/api/ruby/): executable examples and documentation support APIs.
