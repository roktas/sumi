# Sumi Showcase

Sumi Showcase packages the executable examples, their SVG output, and support code for the documentation site.

## Install

```ruby
gem "sumi-showcase", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: false
```

## Contents

The gem is an asset package rather than a runtime API. It contains executable `.sumi` examples and their expected SVG
output. It also contains private build support for the documentation site. The test suite runs each example and
compares its output.

## Ruby compatibility

Requires Ruby 3.4.0 or newer. CI verifies the current Ruby 3.4 release and the development Ruby from `.ruby-version`.

## Native prerequisites

Showcase examples use the top-level Sumi stack. SVG-only examples need no native export gems.

PDF/PNG export workflows match `sumi-sundries` and require the optional Ruby gems `cairo`, `rsvg2`, and `hexapdf`.
On Debian/Ubuntu:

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
- Source: <https://github.com/roktas/sumi/tree/main/showcase>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
