# Sumi Graphics

Sumi Graphics implements the SVG DSL, document profiles, and rendering.

## Install

```ruby
gem "sumi-graphics", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi/graphics"
```

## Require

```ruby
require "sumi/graphics"
```

## Example

```ruby
doc = Sumi::Graphics.SVG(:minimal) { rect width: 3, height: 5 }
puts doc.Render
```

This focused gem exposes `Sumi::Graphics.SVG` and lowercase component constructors. Install the umbrella `sumie` gem
when you need the global `SVG` facade or the `.sumi` script runner.

## Document RDF and PDF XMP

Use `License` on an `:inkscape` document to author root RDF metadata:

```ruby
doc = Sumi::Graphics.SVG :inkscape, width: 40, height: 30 do
  rect width: 20, height: 10
  License title: "Stroke Practice", description: "Printable practice sheets.",
    creator: "A. Creator", rights: "Copyright © 2026 A. Creator. All rights reserved."
end

doc.PDF "practice.pdf" # requires sumi-sundries and optional export tools
```

`License` accepts `title`, `description`, `creator`, `publisher`, `date`, `language`, `rights`, and an optional license
URL (no license is assigned unless supplied). Use `License_CC_*` helpers for Creative Commons licenses.

When exporting PDFs through `sumi-sundries`, Sumi transfers document-root RDF to PDF XMP (keeping nested artwork
metadata local and never inferring dates or license terms). That transfer lazily requires `nokogiri` and `hexapdf`.

## PDF page metadata and controls

`Imprint` attaches a deeply frozen producer declaration to an SVG document without changing its SVG or loading a PDF
backend:

```ruby
doc = Sumi::Graphics.SVG width: 20, height: 20 do
  g id: "outline" do
    rect width: 10, height: 10, fill: "none", stroke: "black"
  end
  Imprint do
    Page name: "Practice", tags: ["practice"]
    Target "ink", selectors: ["#outline"]
    Param "display", targets: ["ink"], property: "display",
      schema: {type: "string", enum: %w[inline none]}
    Param "opacity", targets: ["ink"], property: "stroke-opacity",
      schema: {type: "number", minimum: 0, maximum: 1}
    Group "Ink", parameters: ["opacity"]
    Profiles "print", name: "Printer", parameters: ["opacity"], profiles: [
      {id: "original", name: "Original", overrides: {}},
      {id: "light", name: "Light", overrides: {opacity: 0.4}}
    ]
  end
end

doc.Imprint # deeply frozen Hash with JSON String keys
doc.PDF "drawing.pdf" # requires sumi-sundries (uses Toji when available)
doc.PDF "prepared.pdf", fallback: false
```

- `Imprint` supports `Page` (`name:`, `tags:`, usable alone), `Target` (`selectors:`, optional `fill: true`,
  `display: "none"`), `Param` (`targets:`, `property:`, `schema:`, optional `value:`), `Group`, and `Profiles`.
- `doc.Imprint hash` accepts a Hash directly; invalid declarations raise `Sumi::ArgumentError` before export.
- Document copies safely share an immutable declaration, and separate documents keep separate declarations.
- Calling `doc.PDF` or `doc.PNG` lazily requires `sumi-sundries` (raising `Sumi::MissingComponentError` if absent).
  See the [Output guide](https://sumi.alef.tr/output/#editable-pdf) and the
  [Toji 1.0.0 declaration contract](https://github.com/roktas/toji/blob/v1.0.0/doc/spec/lib.md#svg-declarations)
  for prepared export, `preview:` thumbnails, and fallback behavior.

## Ruby compatibility

Requires Ruby 4.0.0 or newer. CI verifies the development Ruby from `.ruby-version`.

## Native prerequisites

This gem needs only Ruby and its Ruby dependencies for SVG construction and rendering. Using `doc.PDF` or `doc.PNG`
requires `sumi-sundries` and its optional export tools.

## Links

- Documentation: <https://sumi.alef.tr>
- API documentation: <https://sumi.alef.tr/api/ruby/>
- Source: <https://github.com/roktas/sumi/tree/main/graphics>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
