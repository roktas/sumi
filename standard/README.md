# Sumi Standard

Sumi Standard supplies the SVG element and attribute data used by validation.

## Install

```ruby
gem "sumi-standard", git: "https://github.com/roktas/sumi.git", tag: "v1.0.0", require: "sumi/standard"
```

## Require

```ruby
require "sumi/standard"
```

## Example

```ruby
Sumi::Standard.element?(:rect)
Sumi::Standard.attribute?(:width)
Sumi::Standard.conform(:rect, attributes: %i[width height]) # => true
```

The component validates names, attributes, content, and nesting against Sumi's bundled SVG compatibility data.
`conform` raises `Sumi::ValidationError` when a known usage violates that data.

## Ruby compatibility

Requires Ruby 3.4.0 or newer. CI verifies the current Ruby 3.4 release and the development Ruby from `.ruby-version`.

## Native prerequisites

This gem needs only Ruby and its Ruby dependencies.

## Links

- Documentation: <https://sumi.alef.tr>
- API documentation: <https://sumi.alef.tr/api/ruby/>
- Source: <https://github.com/roktas/sumi/tree/main/standard>
- Changelog: <https://github.com/roktas/sumi/blob/main/CHANGELOG.md>
