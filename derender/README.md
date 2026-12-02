# Sumi Derender

Sumi Derender converts SVG or XML back into Sumi DSL source.

## Install

```ruby
gem "sumi-derender", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi/derender"
```

## Require

```ruby
require "sumi/derender"
```

## Example

```ruby
source = "<svg><rect width=\"3\" height=\"5\"/></svg>"
puts Sumi::Derender.derender(source)
# SVG do
#   rect width: 3, height: 5
# end

source = '<svg><rect id="mark" style="fill: red" width="3"/></svg>'
puts Sumi::Derender.derender(source, omit: %i[id style])
# SVG do
#   rect width: 3
# end
```

Use `decompile` to inspect an immutable parsed node. Use `evaluate` to add a selected node directly to an existing
Sumi document. Generated source is ordinary Ruby. Review it and integrate it statically instead of evaluating it
dynamically.

Derender reads the XML encoding declaration or byte-order mark. Generated Ruby and rendered XML use UTF-8.
The XML declaration keeps its version and standalone flag, with any encoding field changed to UTF-8.

## Executable

```sh
imus --omit id --omit style drawing.svg
```

Omit the file or pass `-` to read SVG from standard input:

```sh
imus --omit id < drawing.svg
```

`imus` prints generated Sumi source. With `sumie` installed, `--normalize` prints SVG after a round trip through the DSL:

```sh
imus --normalize --omit id --omit style < drawing.svg
```

## Ruby compatibility

Requires Ruby 3.4.0 or newer. CI verifies the current Ruby 3.4 release and the development Ruby from `.ruby-version`.

## Native prerequisites

This gem needs no native libraries of its own. Nokogiri can use platform packages on some Ruby platforms.

## Links

- Documentation: <https://sumi.alef.tr>
- API documentation: <https://sumi.alef.tr/api/ruby/>
- Source: <https://github.com/roktas/sumi/tree/main/derender>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
