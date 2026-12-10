# Derender

## Purpose

Some vector geometry is easier to create in a visual editor. Examples include a Bezier-heavy logo, a traced
illustration, and a hand-adjusted path. Derender brings that SVG/XML into the Sumi element model. Editor-authored
geometry can then participate in Ruby-driven composition, styling, layout, and output.

Do not use Derender as a detour for ordinary shapes or relationships that are clearer in the Sumi DSL. Use it when
SVG/XML is a real input artifact.

## Choose the Relationship

| Intent                                   | Inline content                   | File                                         | Result                    |
| ---------------------------------------- | -------------------------------- | -------------------------------------------- | ------------------------- |
| Inspect an immutable parsed node         | `SVG.Decompile`                  | `SVG.DecompileFile`                          | `Sumi::Derender::Node`   |
| Generate editable Sumi Ruby source      | `SVG.Derender`                   | `SVG.DerenderFile`                           | formatted Ruby String     |
| Add a selected node to an existing tree  | `SVG.Evaluate`                   | `SVG.EvaluateFile`                           | included element      |
| Add a root's children without an ID      | `SVG.EvaluateChildren xml, self` | `SVG.EvaluateChildrenFile "brand.svg", self` | frozen child snapshot |
| Include a group by ID in a drawing block | —                                | `Include "brand.svg", "logo"`                | included element      |
| Include that group's children in a block | —                                | `IncludeChildren "brand.svg", "logo"`        | frozen child snapshot     |

Use `DerenderFile` when generated Ruby becomes the maintained source. Use `Include`, `EvaluateFile`, or their children
variants when the editor file remains the geometry source. Use `DecompileFile` to inspect names, attributes,
namespaces, metadata, and children. Choose one maintained representation. Do not maintain editor SVG and generated
Sumi in parallel.

Keep the editor file as the geometry source and compose a selected group in Sumi:

```ruby
SVG do
  Include "brand.svg", "logo"
end.Save "badge.svg"
```

Add inline content to an existing document by passing the target explicitly:

```ruby
drawing = SVG :minimal
SVG.Evaluate '<circle id="mark" r="4"/>', drawing, omit: :id
drawing.Render
```

Generate Ruby for review and integration into the maintained source instead:

```ruby
source = SVG.DerenderFile "brand.svg", id: "logo"
puts source
```

For the children of a group with an ID, call `IncludeChildren "brand.svg", "logo"` inside a drawing block.
For an SVG root with no ID, pass the current target to `SVG.EvaluateChildrenFile` and omit `id:`.

```ruby
SVG do
  SVG.EvaluateChildrenFile "brand.svg", self
end.Save "artwork.svg"
```

Use `imus` to print Sumi source and `imus --normalize` to print SVG after a round trip through the DSL. Both modes
accept repeatable `--omit ATTRIBUTE` flags. Omit the file or pass `-` to read standard input.

Derender reads the XML encoding declaration or byte-order mark. Generated Ruby and rendered XML use UTF-8.
The declaration keeps its version and standalone flag, with any encoding field changed to UTF-8.

A selected subtree can produce a fragment rather than a standalone `.sumi` script. Review the conversion. Then place
it inside the document or callable module that owns it. Do not rename an arbitrary fragment to `.sumi`.

## Selection and Cleanup

Processing instructions retain their target, data, and order as inert XML markup. Custom entity references in the
selected subtree raise `Sumi::ArgumentError` before target mutation. Predefined and numeric references remain valid.
Whole-document conversion rejects nodes after the root except whitespace. Explicit selection ignores unrelated siblings.

- Give reusable editor groups stable IDs and select one with `id:`. `Include` takes that ID as its second positional
  argument.
- Selection preserves namespace scope, but does not copy ancestor transforms, inherited styles, or definitions outside the subtree.
  Include the required context explicitly or select a self-contained ancestor.
- `IncludeChildren` and `EvaluateChildren*` omit the selected wrapper, including its transform and style attributes.
  Use the whole-node form when the wrapper affects appearance.
- Inspect an SVG tree with `SVG.DecompileFile` (or component-level `Sumi::Derender.decompile_file`) before falling back
  to text search. Grep can mistake editor helpers, generated IDs, metadata, or unrelated layers for reusable artwork.
- Use `omit:` with one String/Symbol or an Array of exact, case-sensitive attribute names. Selection happens before
  omission. The omission applies throughout the selected subtree, not only to its root.
  Removing IDs can break `href`, `url(#...)`, and CSS references. Keep referenced IDs or update their consumers together.
- Namespace declarations remain intact, and omitting the `style` attribute does not remove `style` elements. Omit
  style, transform, or geometry attributes only when their behavior is intentionally replaced.
- Expect paths and other low-level editor geometry to remain low-level. Derender preserves the SVG tree. It cannot
  reconstruct the loops, modules, or design operations that originally created it.
- Treat parsing and executing as separate trust boundaries. Derender parses XML as data and direct evaluation builds
  graphics elements without executing generated Ruby. Do not pass generated source to Ruby's dynamic evaluation APIs
  (`eval`, `*_eval`, or `*_exec`), even when the input is trusted. When generated Ruby becomes the maintained
  representation, review it and integrate it statically into the owning source or callable module.
- After renaming or removing a selected id or source path, update its consumers, regenerate derived drawings, and check
  for stale references.

Script mode uses bare names such as `DerenderFile`. Library mode uses the `SVG.` facade. Component-only consumers use
the lowercase `Sumi::Derender` methods and `_file` variants.

Read the [Derender guide](https://sumi.alef.tr/derender/) for the complete workflow and
[`Sumi::Derender` YARD](https://sumi.alef.tr/api/ruby/Sumi/Derender.html) for exact signatures and failure contracts.
