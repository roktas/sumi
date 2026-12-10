# DSL Catalog

This offline index lists every documented Sumi DSL word for the installed version with a tested call form.
Use it to find an exact word, call shape, provider, and context before you check the installed gem YARD
for full signatures, options, and errors.

- **Context:** `script` words are bare in `.sumi` scripts and `SVG.<Word>` in library code (`SVG(...)` works bare in both; `Load` requires an active script execution). `inkscape` words require the `:inkscape` profile or an explicit mixin. Words marked `(callable)` follow the callable-module contract in [ruby.md](ruby.md).
- **Provider → gem:** `toplevel`, `facade`, and `rake helper` live in `sumie`; all other providers live in `sumi-graphics` (mostly under `lib/sumi/graphics/mixtures/`).

## By Task

- **Documents:** `Canvas`, `Document`, `Document!`, `InkscapeTemplateInfo`, `Mixin`, `Pages`, `PagesTabular`, `Paper`, `Paper!`, `PreRender`, `SVG`
- **Composition:** `_`, `Adopt`, `AdoptFirst`, `Ancestral`, `Append`, `base`, `Call`, `CData`, `Classes`, `Classify`, `Comment`, `css`, `Defaults`, `Disidentify`, `Duplicate`, `DuplicateX`, `DuplicateY`, `Element`, `Evaluate`, `EvaluateChildren`, `EvaluateChildrenFile`, `EvaluateFile`, `Forward`, `Group`, `Include`, `IncludeChildren`, `layer`, `Layer`, `layer!`, `Layer!`, `Mixin`, `Module`, `Orphan`, `Prepend`, `RenderChildren`, `Symbol`, `symbol!`, `Symbols`, `With`, `Within`
- **Context & traversal:** `Ancestral`, `Forward`, `Identifiers`, `Is?`, `NS?`, `Root`, `Root?`, `Stay`, `Traverse`, `TraverseUp`, `With`, `Within`
- **Drawing helpers:** `ArcBy`, `ArcTo`, `css`, `Draw`, `Hatch`, `HLineBy`, `HLineTo`, `LineBy`, `LineTo`, `square`, `VLineBy`, `VLineTo`
- **Transforms:** `Align`, `Flip`, `FlipX`, `FlipY`, `Matrix`, `Rotate`, `RotateLeft`, `RotateRight`, `Scale`, `Skew`, `SkewX`, `SkewY`, `Translate`, `TranslateX`, `TranslateY`
- **Layout & repetition:** `Align`, `Canvas`, `Duplicate`, `DuplicateX`, `DuplicateY`, `Grid`, `Hatch`, `Pages`, `PagesTabular`, `Ruler`, `Tile`, `TileX`, `TileY`
- **Round trip & reuse:** `base`, `Call`, `Decompile`, `DecompileFile`, `Derender`, `DerenderFile`, `Element`, `Evaluate`, `EvaluateChildren`, `EvaluateChildrenFile`, `EvaluateFile`, `Include`, `IncludeChildren`, `Load`, `Module`, `sumi`, `Symbols`
- **Quality & inspection:** `CData`, `Comment`, `Disidentify`, `Identifiers`, `Is?`, `Lint`, `NS?`, `PreRender`, `Render`, `Traverse`, `Validate`
- **Output:** `Imprint`, `Out`, `PDF`, `PNG`, `PreRender`, `Render`, `RenderChildren`, `Save`, `Write`
- **Editors & metadata:** `Group`, `InkscapeTemplateInfo`, `layer`, `Layer`, `layer!`, `Layer!`, `License`, `License_CC0`, `License_CC_BY`, `License_CC_BY_NC`, `License_CC_BY_NC_ND`, `License_CC_BY_NC_SA`, `License_CC_BY_ND`, `License_CC_BY_SA`, `License_LAL`, `NS?`, `Pages`, `PagesTabular`, `RDF`, `RDFWork`, `symbol!`
- **Script tools:** `Canvas`, `Decompile`, `DecompileFile`, `Derender`, `DerenderFile`, `Document`, `Document!`, `Evaluate`, `EvaluateChildren`, `EvaluateChildrenFile`, `EvaluateFile`, `Grid`, `Load`, `Mixin`, `Out`, `Paper`, `Paper!`, `Ruler`, `sumi`, `SVG`

## Words

| Word | Context | Provider | Call | Summary |
| --- | --- | --- | --- | --- |
| `_` | `document` | `underscore` | `_ "© 2026 Acme Studio"` | Add floating encoded text or content at the current point in the tree. |
| `Adopt` | `document` | `core` | `export.Adopt toolbar` | Move an existing subtree under a new parent. |
| `AdoptFirst` | `document` | `core` | `status.AdoptFirst legend` | Move an existing subtree to the first position under a parent. |
| `Align` | `document` | `transform` | `title.Align :center, inner: label, outer: card` | Center an element by comparing an inner and outer box. |
| `Ancestral` | `document` | `underscore` | `self.Ancestral` | Read merged `-context` data from the current element and its ancestors. The leading `-` keeps this data in memory and out of SVG output. The nearest element wins when keys repeat. |
| `Append` | `document` | `core` | `button.Append icon, label` | Move existing elements to the end of a new parent's children. |
| `ArcBy` | `document` | `wrappers` | `ArcBy x: 4, y: 12, dx: 20, dy: 0, rx: 10, ry: 6, sweep: true, fill: "none", stroke: "black"` | Draw an SVG elliptical arc to a relative endpoint. |
| `ArcTo` | `document` | `wrappers` | `ArcTo x1: 4, y1: 12, x2: 24, y2: 12, rx: 10, ry: 6, sweep: true, fill: "none", stroke: "black"` | Draw an SVG elliptical arc between absolute endpoints. |
| `base` | `module (callable)` | `graphics::module` | `base { circle r: 8, fill: "seagreen" }` | Register shared drawing steps that run before a callable module's public methods. |
| `Call` | `document (callable)` | `call` | `Call price, 48` | Run a configured Ruby module as a drawing step on the current element. |
| `Canvas` | `script` | `toplevel` | `Canvas width: 80, height: 50, margins: 5` | Build a canvas from a paper profile or explicit dimensions and margins. |
| `CData` | `document` | `validate` | `label.CData` | Join the element's direct text values for SVG validation. |
| `Classes` | `document` | `core` | `text row.Classes.join(" "), y: 12` | Read distinct CSS class names without changing the element. |
| `Classify` | `document` | `core` | `row.Classify :overdue, "needs-review"` | Add CSS class tokens without duplicating existing values. |
| `Comment` | `document` | `underscore` | `Comment "Invoice totals calculated on 2026-07-14"` | Insert a validated XML comment. |
| `css` | `document` | `wrappers` | `css ".alert" => {fill: "tomato", stroke: "white", "stroke-width": 2}` | Turn a Ruby hash into a readable SVG style element. |
| `Decompile` | `script` | `toplevel` | `Decompile '<rect id="mark" width="4" height="2"/>', id: "mark"` | Parse inline SVG/XML into an inspectable immutable Derender node. |
| `DecompileFile` | `script` | `toplevel` | `DecompileFile "shape.svg", id: "mark"` | Parse an SVG/XML file into an inspectable immutable Derender node. |
| `Defaults` | `document` | `core` | `avatar.Defaults r: 16, fill: "gray", stroke: "white"` | Fill only attributes that the element does not already have. |
| `Derender` | `script` | `toplevel` | `Derender '<rect id="mark" width="4"/>', id: "mark"` | Convert inline SVG/XML or a selected id into formatted Sumi source. |
| `DerenderFile` | `script` | `toplevel` | `DerenderFile "shape.svg", id: "mark"` | Convert an SVG/XML file or selected id into formatted Sumi source. |
| `Disidentify` | `document` | `identify` | `art.Disidentify` | Move rendered `id` values to `-id` data while retaining their source identity. The leading `-` keeps the values in memory and out of SVG output. |
| `Document` | `script` | `toplevel` | `Document :catalog_icon, attributes: {viewBox: "0 0 24 24"}` | Define, validate, or look up a document profile without replacing a conflicting definition. |
| `Document!` | `script` | `toplevel` | `Document! :catalog_badge, attributes: {viewBox: "0 0 80 32"}` | Explicitly replace a named document profile. |
| `Draw` | `inkscape` | `hatch` | `Draw Sumi::Geometry::Line.([4, 4], [76, 4]), class: %w[guide trim]` | Draw one or more Geometry objects into the current SVG element. |
| `Duplicate` | `document` | `duplicate` | `source.Duplicate dx: 8 do \|node\| ... end` | Copy an independent subtree and optionally translate or customize it. Copied `id` values move to `-id`; the leading `-` keeps them in memory and out of SVG output. |
| `DuplicateX` | `document` | `duplicate` | `dot.DuplicateX 8` | Copy an element and translate the copy along the x axis. |
| `DuplicateY` | `document` | `duplicate` | `dot.DuplicateY 8` | Copy an element and translate the copy along the y axis. |
| `Element` | `document` | `core` | `Element "custom:mark", "hello", "custom:kind": "spark"` | Build an explicitly named XML element when a bare Ruby call is unsuitable. |
| `Evaluate` | `script` | `toplevel` | `Evaluate '<circle id="mark" r="2"/>', drawing, id: "mark"` | Import an inline SVG/XML node directly under an existing SVG element. |
| `EvaluateChildren` | `script` | `toplevel` | `EvaluateChildren '<g id="marks"><circle r="2"/></g>', drawing, id: "marks"` | Import only the children of an inline SVG/XML node under an existing SVG element. |
| `EvaluateChildrenFile` | `script` | `toplevel` | `EvaluateChildrenFile "shape.svg", drawing, id: "group"` | Import only a selected file node's children under an existing SVG element. |
| `EvaluateFile` | `script` | `toplevel` | `EvaluateFile "shape.svg", drawing, id: "mark"` | Import a selected SVG/XML file node directly under an existing SVG element. |
| `Flip` | `document` | `transform` | `line.Flip` | Append a two-axis reflection to the element's SVG transform list. |
| `FlipX` | `document` | `transform` | `line.FlipX` | Reflect an element horizontally with an SVG scale transform. |
| `FlipY` | `document` | `transform` | `line.FlipY` | Reflect an element vertically with an SVG scale transform. |
| `Forward` | `document` | `core` | `Forward proc { \|node\| node.Classify "forwarded" }, :call` | Pass the current element as the first argument to another receiver. |
| `Grid` | `script` | `toplevel` | `Grid canvas, unit: 1, multiple: 10` | Fit a major/minor grid inside a Canvas, treating its margins as minimums. |
| `Group` | `inkscape (callable)` | `inkscape` | `Group mark, attributes: {id: "approval-mark"}` | Render a callable module inside a regular group with stable wrapper attributes. |
| `Hatch` | `inkscape` | `hatch` | `Hatch no_print, angle: 30, step: 3, class: %w[guide no-print]` | Sweep parallel Geometry lines through a closed shape and draw them. |
| `HLineBy` | `document` | `wrappers` | `HLineBy x: 2, y: 4, length: 12, stroke: "black"` | Draw a relative horizontal path segment from a starting point. |
| `HLineTo` | `document` | `wrappers` | `HLineTo x1: 2, y1: 4, x2: 14, stroke: "black"` | Draw a horizontal path segment to an absolute x coordinate. |
| `Identifiers` | `document` | `identify` | `art.Identifiers["dot"].Classify "indexed"` | Snapshot rendered ids and expose duplicate-id collisions. |
| `Imprint` | `document` | `imprint` | `Imprint do ... end` | Declare PDF page metadata and editable paint controls without changing the SVG. |
| `Include` | `document` | `include` | `Include "shape.svg", "mark", omit: :id` | Import one selected SVG/XML node, optionally omitting unwanted attributes. |
| `IncludeChildren` | `document` | `include` | `IncludeChildren "shape.svg", "group"` | Import only the children of a selected SVG/XML node. |
| `InkscapeTemplateInfo` | `inkscape` | `inkscape` | `InkscapeTemplateInfo name: "Badge", desc: "A tiny badge", author: "Sumi"` | Add Inkscape's reusable-template name, description, and author metadata. |
| `Is?` | `document` | `core` | `dot.Is? :circle` | Ask whether the current element has a particular SVG/XML name. |
| `layer` | `document` | `inkscape` | `layer id: "ink" do ... end` | Build a generic group, or an Inkscape layer when using the Inkscape profile. |
| `Layer` | `inkscape (callable)` | `inkscape` | `Layer labels, attributes: {id: "annotations"}` | Render a callable module inside an Inkscape layer. |
| `layer!` | `document` | `inkscape` | `layer! id: "locked" do ... end` | Build a generic group, or an Inkscape layer marked insensitive to editor interaction. |
| `Layer!` | `inkscape (callable)` | `inkscape` | `Layer! guides, attributes: {id: "print-guides"}` | Render a callable module inside a locked Inkscape layer. |
| `License` | `inkscape` | `RDF` | `License title: "Badge", creator: "Sumi", license: "https://example.test/license"` | Add RDF work metadata with an optional license URL. |
| `License_CC0` | `inkscape` | `RDF` | `License_CC0 title: "Public badge", creator: "Sumi"` | Mark a work with Creative Commons Zero metadata. |
| `License_CC_BY` | `inkscape` | `RDF` | `License_CC_BY title: "Badge", creator: "Sumi"` | Add Creative Commons Attribution 4.0 metadata. |
| `License_CC_BY_NC` | `inkscape` | `RDF` | `License_CC_BY_NC title: "Badge", creator: "Sumi"` | Add Creative Commons Attribution-NonCommercial 4.0 metadata. |
| `License_CC_BY_NC_ND` | `inkscape` | `RDF` | `License_CC_BY_NC_ND title: "Badge", creator: "Sumi"` | Add Creative Commons Attribution-NonCommercial-NoDerivatives 4.0 metadata. |
| `License_CC_BY_NC_SA` | `inkscape` | `RDF` | `License_CC_BY_NC_SA title: "Badge", creator: "Sumi"` | Add Creative Commons Attribution-NonCommercial-ShareAlike 4.0 metadata. |
| `License_CC_BY_ND` | `inkscape` | `RDF` | `License_CC_BY_ND title: "Badge", creator: "Sumi"` | Add Creative Commons Attribution-NoDerivatives 4.0 metadata. |
| `License_CC_BY_SA` | `inkscape` | `RDF` | `License_CC_BY_SA title: "Badge", creator: "Sumi"` | Add Creative Commons Attribution-ShareAlike 4.0 metadata. |
| `License_LAL` | `inkscape` | `RDF` | `License_LAL title: "Badge", creator: "Sumi"` | Add Free Art License metadata. |
| `LineBy` | `document` | `wrappers` | `LineBy x: 2, y: 2, angle: 30, length: 12, stroke: "black"` | Draw a relative line from a screen-space angle and length. |
| `LineTo` | `document` | `wrappers` | `LineTo x1: 2, y1: 2, x2: 14, y2: 8, stroke: "black"` | Draw a line path between two absolute points. |
| `Lint` | `document` | `lint` | `badge.Lint` | Reject structural problems such as duplicate rendered ids. |
| `Load` | `script` | `toplevel` | `Load "part"` | Evaluate another `.sumi` file relative to the active script while preserving the load stack. |
| `Matrix` | `document` | `transform` | `shape.Matrix 1, 0.2, 0, 1, 6, 3` | Append an explicit six-value SVG transformation matrix. |
| `Mixin` | `script` | `toplevel` | `Mixin profile do ... end` | Add a named or anonymous DSL extension to a document profile. |
| `Module` | `facade (callable)` | `facade` | `SVG.Module do ... end` | Build an anonymous callable with public drawing steps and private or protected helpers. |
| `NS?` | `document` | `validate` | `self.NS? :inkscape` | Ask whether a namespace is declared on the element or an ancestor. |
| `Orphan` | `document` | `core` | `spare.Orphan` | Detach an element and retain it as an independent subtree root. |
| `Out` | `document` | `save` | `doc.Out` | Render a checked document to standard output. |
| `Pages` | `inkscape` | `inkscape` | `Pages front` | Declare explicit Inkscape pages inside a namedview. |
| `PagesTabular` | `inkscape` | `inkscape` | `PagesTabular rows: 2, cols: 2, width: 100, height: 60, gap: 5` | Generate a rectangular grid of Inkscape pages. |
| `Paper` | `script` | `toplevel` | `Paper 90, 50, :catalog_card` | Register or verify an idempotent named paper profile. |
| `Paper!` | `script` | `toplevel` | `Paper! 90, 50, :catalog_card` | Explicitly replace a custom named paper profile. |
| `PDF` | `document` | `export` | `doc.PDF "example.pdf"` | Render and export the document as a PDF through the optional native stack. |
| `PNG` | `document` | `export` | `doc.PNG "example.png"` | Render and export the document as a PNG through the optional native stack. |
| `Prepend` | `document` | `core` | `card.Prepend background` | Move existing elements to the beginning of a new parent's children. |
| `PreRender` | `document` | `document::base` | `drawing.PreRender validate: true, lint: true` | Run selected validation and lint checks explicitly before rendering. |
| `RDF` | `inkscape` | `RDF` | `RDF { Element :"cc:Work", "rdf:about": "" }` | Build an RDF metadata container inside an Inkscape document. |
| `RDFWork` | `inkscape` | `RDF` | `RDFWork title: "Badge", creator: "Sumi"` | Describe a work with common Dublin Core and Creative Commons metadata. |
| `Render` | `document` | `render` | `drawing.Render` | Serialize a document, element, or subtree as SVG/XML without running the document checks. |
| `RenderChildren` | `document` | `render` | `drawing.RenderChildren` | Serialize only an element's children, leaving out the element itself. |
| `Root` | `document` | `core` | `dot.Root.equal? self` | Return the topmost element of the current tree, including a detached subtree. |
| `Root?` | `document` | `core` | `self.Root?` | Report whether the element is the document root. |
| `Rotate` | `document` | `transform` | `shape.Rotate 25, 4, 1.5` | Append an SVG rotation, optionally around an explicit center. |
| `RotateLeft` | `document` | `transform` | `line.RotateLeft` | Rotate an element left by a quarter turn. |
| `RotateRight` | `document` | `transform` | `line.RotateRight` | Rotate an element right by a quarter turn. |
| `Ruler` | `script` | `toplevel` | `Ruler brut: 180, unit: 1, multiple: 10` | Fit major and minor intervals into a span without drawing SVG elements. |
| `Save` | `document` | `save` | `doc.Save "example.svg"` | Render a checked document to an SVG file. |
| `Scale` | `document` | `transform` | `dot.Scale 1.5, 0.75` | Append a one- or two-axis SVG scale transform. |
| `Skew` | `document` | `transform` | `shape.Skew 12, -4` | Append a combined horizontal and vertical SVG skew matrix transform. |
| `SkewX` | `document` | `transform` | `shape.SkewX 12` | Append a horizontal SVG skew transform. |
| `SkewY` | `document` | `transform` | `shape.SkewY 12` | Append a vertical SVG skew transform. |
| `square` | `document` | `wrappers` | `square x: 2, y: 2, length: 8, rx: 1` | Draw a square through the familiar SVG rect vocabulary. |
| `Stay` | `document` | `core` | `Traverse { \|node\| Stay node if node[:id] == "target" }` | Stop a traversal immediately and return a selected value. |
| `sumi` | `rake` | `rake helper` | `sumi "drawing", "front", theme: :dark` | Run a `.sumi` script directly inside a Rake task with positional and keyword arguments. |
| `SVG` | `script` | `toplevel` | `SVG :minimal do ... end` | Create an SVG document from a profile, canvas, and drawing block. |
| `Symbol` | `document` | `wrappers` | `Symbol "status dot" do ... end` | Build a titled SVG symbol with an id derived from its human-readable name. |
| `symbol!` | `document` | `inkscape` | `symbol! id: "hidden" do ... end` | Define a hidden symbol group inside defs on Inkscape, or a plain SVG symbol element in other profiles. |
| `Symbols` | `inkscape (callable)` | `symbols` | `Symbols icons` | Collect symbols declared by a callable module into a defs element. |
| `Tile` | `document` | `tile` | `Tile "seat-map", nx: 4, ny: 3, dx: 8, dy: 8 do ... end` | Define one template and place references across a two-dimensional grid. |
| `TileX` | `document` | `tile` | `TileX "ticket-holes", n: 8, d: 6 do ... end` | Define one template and place references at a fixed horizontal interval. |
| `TileY` | `document` | `tile` | `TileY "timeline", n: 5, d: 10 do ... end` | Define one template and place references at a fixed vertical interval. |
| `Translate` | `document` | `transform` | `dot.Translate 8, 4` | Append a two-axis SVG translation. |
| `TranslateX` | `document` | `transform` | `dot.TranslateX 8` | Append a horizontal SVG translation. |
| `TranslateY` | `document` | `transform` | `dot.TranslateY 8` | Append a vertical SVG translation. |
| `Traverse` | `document` | `core` | `Traverse { \|node\| node.Classify "visited" }` | Walk an element and its descendants in document order. |
| `TraverseUp` | `document` | `core` | `dot.TraverseUp { \|node\| node[:"data-seen"] = true }` | Walk from an element toward the root through its ancestors. |
| `Validate` | `document` | `validate` | `badge.Validate` | Check SVG element, attribute, namespace, and content rules immediately. |
| `VLineBy` | `document` | `wrappers` | `VLineBy x: 4, y: 2, length: 12, stroke: "black"` | Draw a relative vertical path segment from a starting point. |
| `VLineTo` | `document` | `wrappers` | `VLineTo x1: 4, y1: 2, y2: 14, stroke: "black"` | Draw a vertical path segment to an absolute y coordinate. |
| `With` | `document` | `core` | `marker.With "note" do \|label\| ... end` | Run a block in the element's parent context while returning the original element. |
| `Within` | `document` | `core` | `dot.Within receiver: target do ... end` | Evaluate a block in another element's DSL context while retaining the caller. |
| `Write` | `document` | `save` | `doc.Write "example.svg"` | Render a checked document to an explicit destination path without Save's default path or backup helpers. |
