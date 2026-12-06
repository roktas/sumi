# Ruby Discipline

A `.sumi` file is executable Ruby evaluated with Sumi's drawing vocabulary. It is not a separate template language or
configuration format. Apply ordinary Ruby design and readability rules unless the compact DSL form is clearer.

- Use local variables for local drawing state and constants for genuine module/script invariants.
- Use Arrays, Hashes, ranges, loops, Enumerables, methods, and modules directly. Do not recreate them as a second DSL.
- Separate input data from drawing behavior when that makes either easier to read or test.
- Extract reusable drawing behavior into ordinary methods or `SVG::Module`. Use `SVG::Modules` for an owned nested
  module family.
- Prefer explicit arguments and return values over hidden global state, dynamic evaluation, monkey patches, or unnecessary
  metaprogramming.
- Keep side effects at the output boundary: build a document, then `Render`, `Save`, `Out`, `PDF`, or `PNG` deliberately.
- Preserve the surrounding project's Ruby version, naming, error, test, and formatting conventions.
- Hand-format `.sumi` source for DSL readability. Do not run a broad Ruby formatter or autocorrect over `.sumi`
  files when it flattens or obscures the drawing.

## Preserve the DSL Shape

Let drawing code read as a Sumi program rather than mechanically parenthesized Ruby. Use braces for a one-line block.
Use `do`/`end` for a multiline block. Omit optional parentheses from statement-like SVG elements and Sumi operations.
Keep parentheses where Ruby grammar requires them or in compact one-line chained expressions such as
`SVG(:minimal) { ... }.first`.

Avoid:

```ruby
SVG(width: 16, height: 12) do
  g({ id: "mark" }) do
    rect({ x: 2, y: 2, width: 12, height: 8 })
    circle({ cx: 8, cy: 6, r: 3 })
  end
end.Save("mark.svg")
```

Prefer:

```ruby
SVG width: 16, height: 12 do
  g id: "mark" do
    rect x: 2, y: 2, width: 12, height: 8
    circle cx: 8, cy: 6, r: 3
  end
end.Save "mark.svg"
```

The first form is valid Ruby. It hides the drawing vocabulary's visual rhythm.

## Prefer Sumi Words Over Raw Strings and Boilerplate

Reach for Sumi's named operations before writing raw SVG strings or boilerplate Ruby loops:

| Avoid                                               | Prefer                                                                  |
| --------------------------------------------------- | ----------------------------------------------------------------------- |
| `transform: "translate(...) rotate(...)"`           | `.Translate(...)`, `.Rotate(...)`, `.Scale(...)`, `.FlipX` / `.FlipY`   |
| `style: "..."` or raw inline `<style>` text         | `css "..." => { ... }` or SVG keyword presentation attributes           |
| `path d: "M ... L ..."` / `"M ... A ..."`           | `LineTo`, `LineBy`, `HLineTo`, `HLineBy`, `VLineTo`, `VLineBy`, `ArcTo`, `ArcBy` |
| `rect width: s, height: s` for an exact square      | `square length: s`                                                      |
| Manual `n.times` repeating `use` or cloned subtrees | `Tile` / `TileX` / `TileY` (plus `proc:`) or `Duplicate*`; `Ruler` / `Grid` for divisions |
| Manual margin `viewBox` and root `Translate` offsets | `Canvas(..., margins:)`                                                 |

Use native SVG attributes only where SVG specifies a distinct attribute such as `patternTransform` on `pattern`.

```ruby
canvas = SVG.Canvas width: 40, height: 20, unit: :px, margins: 4

svg = SVG canvas do
  css ".tick" => { stroke: "purple" }
  VLineBy x: 10, y: 0, length: 6, class: "tick"
  square(length: 8, fill: "purple").Translate(20, 6).Rotate 45, 24, 10
end.Render
```

## Block Grammar and Scope

Two Ruby syntax rules matter inside Sumi blocks:

- **Braces bind tighter than `do`/`end`.** An argument-bearing one-line block with `{ ... }` needs parentheses around
  its arguments (`Symbol("dot") { circle r: 4 }`, `g(id: "marks") { rect width: 8, height: 4 }`); a `do`/`end` block
  can omit them. Keep parentheses when the first argument begins with unary minus, such as `Rotate(-angle, cx, cy)`.
- **`self` inside element blocks is the active SVG element.** Drawing blocks evaluate via `instance_eval`, so outer
  local variables work directly, whereas outer class/instance helper methods do not dispatch inside the block. Extract
  reusable drawing logic into a local lambda, an `SVG.Module` invoked with `Call`, or explicit facade calls such as
  `SVG.Evaluate`.

## Choose Where Helpers Live

- Use `SVG.Module` for drawing code that works with different document profiles without adding methods to them.
  Invoke it explicitly with `Call` or another callable wrapper. Every public instance method is a drawing step, so keep
  non-step helpers private or protected. Those helpers run on the callable receiver rather than the SVG document.
- Subclass `SVG::Document::Base` when every document of a new type needs the same helper methods. The methods can
  be called directly in the drawing block, and subclasses inherit them.
- Use `SVG.Mixin` to add methods to a document class after it has been defined or from another library. It changes the
  target class and its subclasses. Targeting `SVG::Document::Base` changes every descendant profile process-wide.

## Callable Modules

Build an anonymous callable module with `SVG.Module`, or extend an existing Ruby module with `SVG::Module`. Its public
instance methods are drawing steps. Name the only step `call`, or give several steps descriptive names. Private methods
remain ordinary implementation helpers. A focused `require "sumi/graphics"` consumer creates an ordinary `Module`
and extends it with `Sumi::Graphics::Module`. Use `Sumi::Graphics::Modules` for a named module family.

`base` registers argument-independent invariant SVG content that runs once per invocation before the public drawing
steps. It is not general initialization or an ordering hook.

```ruby
Badge = SVG.Module do
  base { css ".badge" => {fill: "tomato"} }
  def call(label:) = text label, class: "badge"
end

SVG :minimal do
  Call Badge, label: "OK"
end.Render
```

`Call` draws directly on any profile. On an `:inkscape` profile, `Group`, `Layer`, and `Layer!` wrap the same
invocation in a group, normal layer, or insensitive layer, and `Symbols` expands the public steps into reusable
symbols. Lowercase `layer` and `layer!` open explicit layer blocks in `:inkscape` and fall back to plain `g` groups in
other profiles. Use `SVG::Modules` only when one namespace owns a nested family of callable modules.

Ruby arithmetic is appropriate for domain data and values the program must know. It does not supersede the renderer
ownership rule in [drawing.md](drawing.md): idiomatic Ruby can still be the wrong layer for a rendering calculation.

Use [Compose](https://sumi.alef.tr/compose/) for callable modules,
[Documents](https://sumi.alef.tr/documents/#document-types) for document classes and mixtures, and
[Usage](https://sumi.alef.tr/usage/) for script and library behavior.
