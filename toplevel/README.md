# Sumi

The `sumie` gem provides the top-level API and the `.sumi` script runner.

## Install

```ruby
gem "sumie", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi"
```

## Require

```ruby
require "sumi"
```

## Example

```ruby
SVG :minimal do
  rect width: 3, height: 5
end.call
```

## Executables

```sh
sumi drawing.sumi
imus --normalize drawing.svg
```

Both commands read standard input when the file is omitted or `-`. For `sumi`, implicit `Save`, `PDF`, and `PNG`
destinations use `output` as the input name. Use `--as NAME` to choose another basename:

```sh
sumi --as badge < drawing.sumi
imus --normalize < drawing.svg > normalized.svg
```

`NAME` cannot include a directory. An explicit output path or `default:` argument in the script remains authoritative.
With a file operand, `--as` keeps the file's source directory so relative `Load` calls continue to resolve there.

`sumi --skill` prints the validated path of the matching packaged agent skill. See the
[Appendix documentation](https://github.com/roktas/sumi/tree/main/appendix) for installation guidance.

`imus` prints Sumi source from SVG. Use `imus --normalize` to evaluate that source and print normalized SVG.

## Ruby compatibility

Requires Ruby 3.4.0 or newer. CI verifies the current Ruby 3.4 release and the development Ruby from `.ruby-version`.

## Native prerequisites

The top-level gem installs Sumi's standard components without native export gems. SVG-only scripts need no native
packages beyond the standard Ruby dependencies.

PDF/PNG export helpers come from `sumi-sundries` and lazily load the optional Ruby gems `cairo`, `rsvg2`, and
`hexapdf`. On Debian/Ubuntu:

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
- Source: <https://github.com/roktas/sumi/tree/main/toplevel>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
