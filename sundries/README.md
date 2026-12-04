# Sumi Sundries

Sumi Sundries contains shared layout objects and optional export tools.

## Install

```ruby
gem "sumi-sundries", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi/sundries"
```

## Require

```ruby
require "sumi/sundries"
```

## Example

```ruby
x = Sumi::Sundries::Ruler.new(brut: 80, unit: 1, multiple: 10, margins: [5])
y = Sumi::Sundries::Ruler.new(brut: 50, unit: 1, multiple: 10, margins: [5])
grid = Sumi::Sundries::Grid[x, y]

grid.x.major.lines.size # => 5
grid.canvas.margin.to_a # => [5.0, 5.0, 5.0, 5.0]
```

Rulers, grids, and tiles are inspectable Ruby values. They create no SVG elements by themselves. Pass their geometry
to Sumi Graphics when the document needs it.

## Prepared PDF export

Sumi uses the native Toji CLI for SVG sources with an Imprint declaration or a PNG preview.
Toji reads temporary files through argument arrays and publishes one PDF with the declared metadata and paint controls.
Successful preparation replaces the destination atomically.
Parallel calls use separate temporary directories and share no producer state.

```ruby
require "sumi/sundries"

Sumi::Sundries::Export.call(svg, "drawing.pdf", declaration: declaration)
Sumi::Sundries::Export.call(svg, "prepared.pdf", declaration: declaration, fallback: false)
Sumi::Sundries::Imprint.call(svg, "prepared.pdf", declaration: declaration)
Sumi::Sundries::Imprint.available?
```

- `declaration` is a JSON-compatible Hash (such as `drawing.Imprint`), and `preview: png_bytes` passes a separate PNG
  thumbnail. Page metadata and previews also work with empty `targets` and `parameters`.
- With the default `fallback: true`, a missing or failing Toji CLI warns and falls back to ordinary PDF export (without
  prepared metadata, controls, or previews). `fallback: false` and `Imprint.call` raise `Sumi::Sundries::Imprint::Error`.
- Invalid arguments, filesystem errors, and interrupts always raise without fallback. CSS insertion and the source
  callback run once, including after a fallback.

Toji is optional and requires the native [Toji 1.0.0](https://github.com/roktas/toji/releases/tag/v1.0.0) CLI on `PATH`
(`toji --help` must list `imprint`; inspect prepared files with `toji describe`). `Imprint.available?` checks `PATH`,
and `Imprint.fingerprint` returns the executable digest and native dependency report for caches (or `nil` when absent).
Without document RDF, prepared export runs without the `cairo`, `rsvg2`, and `hexapdf` gems.

## Document metadata

PDF export reads document-root SVG RDF and writes equivalent XMP in ordinary and
prepared output. It accepts the `dc:title`, `dc:description`, `dc:creator`,
`dc:publisher`, `dc:date`, `dc:language`, `dc:rights`, and `cc:license` fields.
Nested artwork metadata is not used. Literal text, RDF arrays, and a single
`x-default` language alternative are supported. Duplicate document fields and other
language alternatives raise `Sumi::ArgumentError` instead of discarding information.

For a composed PDF, supply its publication metadata after assembly:

```ruby
Sumi::Sundries::Export.metadata("assembled.pdf", "publication.pdf",
  title: "Stroke Practice", description: "A collection of practice sheets.",
  creator: "A. Creator", rights: "Copyright © 2026 A. Creator. All rights reserved.")
Sumi::Sundries::Export.metadata!("publication.pdf", title: "Revised Title")
```

The supported keyword names match the RDF fields without namespace prefixes.
`creator`, `publisher`, `date`, and `language` accept a String or an Array of Strings.
Other fields accept a String. Supplied fields replace the corresponding document
properties. Other XMP, pages, and attachments are retained. Title, description, and
creator also update the PDF Info title, subject, and author. No dates are added.
The destination is replaced atomically after a successful write.

RDF transfer and PDF metadata editing lazily require `nokogiri` and `hexapdf`.
Install them separately when using these features:

```sh
gem install nokogiri hexapdf
```

## Ruby compatibility

Requires Ruby 4.0.0 or newer. CI verifies the development Ruby from `.ruby-version`.

## Native prerequisites

Basic ruler, grid, and tile helpers need only Ruby dependencies. Installing `sumi-sundries` does not install native
export gems.

System export helpers invoke external commands on `PATH`:

- `a5_on_a4`, `a5_on_a4!`, and `unite` require `pdfcpu` (using its built-in defaults without personal pdfcpu configuration).
- `rsvg` requires `rsvg-convert` from librsvg.
- `inkscape` requires `inkscape`.

Ordinary PDF/PNG export helpers load the optional Ruby gems `cairo`, `rsvg2`, and `hexapdf` only when export is used. Install
their system libraries and gems separately:

```sh
sudo apt-get update
sudo apt-get install -y libcairo2-dev libgdk-pixbuf-2.0-dev libgirepository1.0-dev libglib2.0-dev librsvg2-dev pkg-config
gem install cairo rsvg2 hexapdf
```

On macOS with Homebrew:

```sh
brew install cairo gdk-pixbuf gobject-introspection librsvg pkg-config
gem install cairo rsvg2 hexapdf
```

## Links

- Documentation: <https://sumi.alef.tr>
- API documentation: <https://sumi.alef.tr/api/ruby/>
- Source: <https://github.com/roktas/sumi/tree/main/sundries>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
