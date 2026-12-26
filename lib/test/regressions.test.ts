import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { globSync } from "node:fs"
import { resolve } from "node:path"
import { test } from "node:test"
import {
  Canvas,
  Flip,
  G,
  M,
  Paper,
  Rotate,
  SVG,
  Scene,
  Tile,
  choices,
  color,
  def,
  deg,
  exportSVG,
  hashes,
  inch,
  inputCheck,
  margin,
  mm,
  numbers,
  param,
  percent,
  preRender,
  px,
  range,
  resolveParams,
  solveHandle,
  text,
  tileIndices,
  withStyles,
} from "@elifba/sumi"
import { decodePaintRules, element, geometric } from "@elifba/sumi/core"
import { Grid } from "@elifba/sumi/canvas"
import { jsx } from "@elifba/sumi/jsx-runtime"
import { jsxDEV } from "@elifba/sumi/jsx-dev-runtime"
import { minContrast, minMargin, noFill, repair, verify, withinCanvas } from "@elifba/sumi/audit"
import { include, parse, sanitize, scopedStyle } from "@elifba/sumi/derender"
import { exportProof } from "@elifba/sumi/export"
import { UnknownWidthError } from "@elifba/sumi/geometry"
import pkg from "#manifest" with { type: "json" }

test("Derender round-trips every exported example including textPath and pattern", () => {
  const examples = globSync("doc/examples/*.svgx").toSorted()
  assert.ok(examples.includes("doc/examples/arc.svgx"))
  assert.ok(examples.includes("doc/examples/weave.svgx"))
  for (const file of examples) {
    const svg = execFileSync(process.execPath, [resolve(pkg.bin.svgx), file], { encoding: "utf8" })
    const reserialized = exportSVG(parse(svg))
    assert.match(reserialized, /<svg[\s>]/, file)
  }
})

test("Unified SVG hydrates length Params in the target Canvas unit and supports dynamic sheet options", () => {
  const pxDrawing = SVG({ params: { r: px(20) }, size: 100, unit: "px" }, (p) => element("circle", { r: p.r }))
  assert.match(exportSVG(pxDrawing()), /r="20"/)

  const dynamicPaper = SVG(
    {
      params: { sheet: param.paper(Paper.a6, [Paper.a6, Paper.a5]), pad: mm(5) },
      paper: (p) => p.sheet,
      margin: (p) => p.pad,
    },
    (_p, _s, { canvas }) => element("rect", { width: canvas.inner.width, height: canvas.inner.height }),
  )
  const a5 = exportSVG(dynamicPaper({ sheet: "a5" }))
  assert.match(a5, /width="148mm"/)
  assert.match(a5, /height="210mm"/)
})

test("sanitize(withStyles(...)) resolves paint server URLs at full precision and preserves hoisted rules", () => {
  const gradSvg = `<svg width="20" height="20"><defs><linearGradient id="g"><stop offset="0" stop-color="red"/></linearGradient></defs><rect class="a" width="10" height="10"/></svg>`
  const styled = sanitize(
    withStyles(include(gradSvg), { paint: { ".a": { fill: "url(#g)", strokeWidth: 0.1234567891 } } }),
  )
  const tree = preRender(styled, { precision: 10 })
  const rectNode = tree.root.children.find((c) => c.kind === "element" && c.tag === "rect")
  assert.equal(rectNode?.kind === "element" && rectNode.css.fill, "url(#g)")
  const out = exportSVG(
    withStyles(parse('<svg width="10" height="10"><rect class="a" width="4" height="4"/></svg>'), {
      rules: { ".a": { fill: "navy" } },
    }),
    { precision: 10 },
  )
  assert.match(out, /fill:\s*navy|fill="navy"/)
})

test("color() canonicalizes functional colors and bare hex, and stop-opacity accepts Style refs", () => {
  assert.equal(color("none").default, "none")
  assert.equal(color("currentColor").default, "currentColor")
  assert.equal(color("rgb(10, 20, 30)").default, "#0a141e")
  assert.equal(color("hsl(120, 50%, 50%)").default, "#40bf40")
  assert.equal(color("0a141e").default, "#0a141e")
  const grad = SVG({ size: 20, params: {}, style: { alpha: percent(40), tint: color("crimson") } }, (_p, s) => [
    element("defs", {
      children: element("linearGradient", {
        id: "grad",
        children: element("stop", { offset: 0, "stop-color": s.tint, "stop-opacity": s.alpha }),
      }),
    }),
    element("rect", { width: 10, height: 10, fill: "url(#grad)" }),
  ])
  assert.match(exportSVG(grad()), /stop-opacity="0.4"/)
  assert.match(exportSVG(grad()), /<linearGradient id="grad"/)
})

test("Authored vocabulary allows expanded gradients, filter on rect, stroke-miterlimit, vector-effect, and strict drop-shadow", () => {
  const doc = SVG({
    size: 40,
    children: [
      element("defs", {
        children: element("radialGradient", {
          id: "rg",
          fx: "0.3",
          fy: "0.4",
          fr: "0.1",
          gradientUnits: "objectBoundingBox",
          spreadMethod: "reflect",
          children: element("stop", { offset: 1, "stop-color": "blue" }),
        }),
      }),
      element("rect", {
        width: 20,
        height: 20,
        fill: "url(#rg)",
        filter: "drop-shadow(1px 2px 3px rgba(0, 0, 0, 0.5))",
        "stroke-miterlimit": 6,
        "vector-effect": "non-scaling-stroke",
      }),
    ],
  })
  assert.match(exportSVG(doc), /vector-effect="non-scaling-stroke"/)
  assert.throws(() =>
    exportSVG(
      SVG({
        size: 10,
        children: element("rect", { width: 4, height: 4, filter: "drop-shadow(....px 0px 0px rgba(,,,,))" }),
      }),
    ),
  )
})

test("Derender CSS supports escaped dotted IDs and Unicode NCNames in url()", () => {
  const xml = `<svg width="20" height="20"><defs><linearGradient id="renk"><stop offset="0" stop-color="green"/></linearGradient></defs><style>#ZIGZ\\.DOWN { fill: url(#renk); }</style><rect id="ZIGZ.DOWN" width="5" height="5"/></svg>`
  const tree = preRender(parse(xml))
  assert.equal(tree.ids.get("ZIGZ.DOWN")?.css.fill, "url(#renk)")
})

test("Param builders support margin overrides, unit-family range checks, numbers, choices, and inch kind", () => {
  const m = { pad: margin(5, 10) }
  assert.deepEqual(resolveParams(m, { pad: [8] }).pad, [8])
  assert.deepEqual(resolveParams(m, { pad: [1, 2, 3, 4] }).pad, [1, 2, 3, 4])
  assert.throws(() => resolveParams({ r: range(mm(10), deg(20)) }, { r: [10, 20] }))
  assert.deepEqual(resolveParams({ list: numbers([1, 2, 3]) }).list, [1, 2, 3])
  assert.deepEqual(resolveParams({ picks: choices("a", "b") }).picks, ["a"])
  assert.equal(inch(1).kind, "in")
})

test("Scene opacity, single-child group with title, slanted rounded rect, and lazy localSize hold", () => {
  const doc = SVG({
    size: 40,
    children: [
      element("g", {
        id: "grp",
        children: [element("title", { children: "Dot" }), element("circle", { cx: 10, cy: 10, r: 4 })],
      }),
      element("rect", { id: "rr", x: 2, y: 2, width: 10, height: 6, rx: 2, ry: 2 }),
    ],
  })
  const scene = Scene(doc)
  const rr = scene.localBounds("#rr", { slant: 15 })
  assert.ok(rr.width > 10)
  assert.equal(scene.localSize("#rr", { precision: 2 }).width, 10)
  assert.equal(scene.contains("#grp", "#grp").length, 0)
  const withInitial = parse(
    '<svg width="20" height="20"><rect id="under" x="2" y="2" width="4" height="4" fill="blue"/><rect id="a" width="10" height="10" fill="initial"/><rect id="b" width="10" height="10" fill="red" fill-opacity="inherit"/></svg>',
  )
  const occludedScene = Scene(withInitial)
  assert.equal(occludedScene.occluded("#under", "#a")[0]?.occluded, "needs-dom")
  assert.equal(occludedScene.occluded("#under", "#b")[0]?.occluded, "needs-dom")
})

test("Math and geometry exactness: tan/cot symmetry, turn period, inset validation, 1-node close, UnknownWidthError", () => {
  assert.equal(M.tan(45), 1)
  assert.equal(M.tan(135), -1)
  assert.equal(M.cot(45), 1)
  assert.equal(M.turn(170, 10, { period: 180 }), 20)
  assert.throws(() => G.inset({ x: 0, y: 0, width: -2, height: -2 }, 1), RangeError)
  assert.throws(() => G.path({ x: 0, y: 0 }).close(), RangeError)
  assert.equal(typeof UnknownWidthError, "function")
})

test("Flip pivot, default hashes canvas, minContrast named colors, profile null solveHandle, Tile def hoisting and tileIndices", async () => {
  assert.equal(Flip.X(30).toString(), "translate(60 0) scale(-1 1)")
  const simple = preRender(
    SVG({
      canvas: Canvas({ width: 20, height: 20 }),
      children: element("rect", { width: 5, height: 5, fill: "crimson" }),
    }),
  )
  assert.deepEqual(await hashes(simple), await hashes(simple, Canvas({ width: 20, height: 20 })))
  const contrastReport = verify(
    { params: {}, style: {}, rules: {}, scene: Scene(simple) },
    { checks: [minContrast(2, "navy")] },
  )
  assert.equal(contrastReport.findings[0]?.status, "pass")

  const grip = SVG(
    { params: { x: mm(5) }, canvas: Canvas({ width: 20, height: 20 }), profiles: { dark: {} } },
    ({ x }, _s, { Handle }) => Handle({ id: "p", at: { x, y: 5 }, vary: ["x"] }),
  )
  const solved = solveHandle(
    { drawing: grip, revision: "r1", profile: null },
    "p",
    { x: 8, y: 5 },
    { pointer: { x: 5, y: 5 }, params: { x: 5 } },
  )
  assert.equal(solved.status, "ok")

  const tiled = SVG({
    size: 40,
    children: [
      Tile.X({ def: "unit", n: 2, d: 10, children: element("circle", { r: 2 }) }),
      Tile.X({ def: "unit", n: 2, d: 10, children: element("circle", { r: 2 }) }),
    ],
  })
  assert.equal((exportSVG(tiled).match(/<defs>/g) ?? []).length, 1)
  assert.throws(() => Tile.X({ href: "#unit", n: 200001, d: 1 }), RangeError)
  const tiledTree = preRender(tiled)
  assert.deepEqual(tileIndices(tiledTree.root, "col"), [1, 2])
})

test("scopedStyle and high-level include options isolate imported SVG cleanly", () => {
  const styleNode = scopedStyle("#scope", { ".line": { stroke: "navy", strokeWidth: 0.5 } }, { id: "scoped" })
  assert.equal(styleNode.kind, "element")
  const xml = `<svg width="40" height="40" viewBox="0 0 40 40"><rect class="old" width="20" height="20" fill="red"/></svg>`
  const imported = include(xml, {
    stripClasses: true,
    rules: { rect: { fill: "blue" } },
    viewport: { width: 20, height: 20 },
  })
  const out = exportSVG(imported)
  assert.doesNotMatch(out, /class="old"/)
  assert.match(out, /fill:\s*blue|fill="blue"/)
})

const dotDef = (docText: string) => def(element("circle", { id: "dot", r: 1, doc: docText }))
const nestedDef = (docText: string) =>
  def(element("g", { id: "grp", children: element("circle", { r: 1, doc: docText }) }))

test("Conflicting def doc and author scopes fail while identical declarations deduplicate", async () => {
  assert.throws(
    () => exportSVG(SVG({ size: 20, children: [dotDef("fixed"), dotDef("editable")] })),
    /Conflicting definition dot/,
  )
  assert.throws(
    () => exportSVG(SVG({ size: 20, children: [nestedDef("fixed"), nestedDef("editable")] })),
    /Conflicting definition grp/,
  )
  const identical = SVG({ size: 20, children: [dotDef("fixed"), dotDef("fixed")] })
  const plain = SVG({ size: 20, children: [def(element("circle", { id: "dot", r: 1 }))] })
  assert.equal(exportSVG(identical), exportSVG(plain))
  assert.deepEqual(await hashes(preRender(identical)), await hashes(preRender(plain)))

  const scoped = SVG({
    size: 20,
    children: [
      element("defs", { doc: "Library only" }),
      element("g", { doc: "Group note", children: def(element("circle", { id: "x", r: 2 })) }),
      element("use", { id: "instance", href: "#x" }),
    ],
  })
  const docs = Scene(scoped)
    .doc("#instance/#x")
    .map((entry) => entry.text)
  assert.ok(docs.includes("Group note"))
  assert.ok(!docs.includes("Library only"))
  assert.throws(
    () =>
      exportSVG(
        SVG({
          size: 20,
          children: [
            element("g", { doc: "Scope A", children: def(element("circle", { id: "shared", r: 1 })) }),
            element("g", { doc: "Scope B", children: def(element("circle", { id: "shared", r: 1 })) }),
          ],
        }),
      ),
    /Conflicting definition shared/,
  )
  const sameScope = SVG({
    size: 20,
    children: element("g", {
      doc: "Shared",
      children: [def(element("circle", { id: "same", r: 1 })), def(element("circle", { id: "same", r: 1 }))],
    }),
  })
  assert.match(exportSVG(sameScope), /id="same"/)
})

test("Drop-shadow filters preserve geometry and mark ink unknown unless transparent", () => {
  const sheet = Canvas({ width: 20, height: 20, unit: "px" })
  const doc = SVG({
    canvas: sheet,
    children: element("rect", {
      id: "box",
      x: 14,
      y: 6,
      width: 4,
      height: 4,
      filter: "drop-shadow(4px 0px 0px rgba(0, 0, 0, 1))",
    }),
  })
  const scene = Scene(doc)
  const box = scene.select("#box")[0]
  assert.ok(box)
  assert.equal(box.boundsKind.geometry, "analytic")
  assert.equal(box.boundsKind.stroke, "analytic")
  assert.equal(box.boundsKind.ink, "unknown")
  assert.equal(box.inkBounds, null)
  const report = verify({ params: {}, style: {}, rules: {}, scene }, { checks: [withinCanvas("trim"), minMargin(0.5)] })
  assert.deepEqual(
    report.findings.map((f) => f.status),
    ["needs-dom", "needs-dom"],
  )
  const clear = SVG({
    canvas: sheet,
    children: element("rect", {
      id: "box",
      x: 14,
      y: 6,
      width: 4,
      height: 4,
      filter: "drop-shadow(4px 0px 0px rgba(0, 0, 0, 0))",
    }),
  })
  assert.equal(Scene(clear).select("#box")[0]?.boundsKind.ink, "analytic")
})

test("Pattern gaps stay uncertain for ink while zero-opacity gradients contribute no ink", () => {
  const patterned = SVG({
    size: 20,
    children: [
      element("defs", {
        children: element("pattern", {
          id: "stripes",
          width: 10,
          height: 10,
          patternUnits: "userSpaceOnUse",
          children: element("rect", { width: 1, height: 10, fill: "black" }),
        }),
      }),
      element("rect", { id: "bg", width: 20, height: 20, fill: "url(#stripes)" }),
      element("rect", { id: "probe", x: 3, y: 3, width: 1, height: 1, fill: "black" }),
    ],
  })
  const pScene = Scene(patterned)
  assert.equal(pScene.select("#bg")[0]?.boundsKind.geometry, "analytic")
  assert.equal(pScene.select("#bg")[0]?.boundsKind.ink, "unknown")
  assert.equal(pScene.distance("#bg", "#probe", "ink")[0]?.distance, "needs-dom")
  assert.equal(pScene.distance("#bg", "#probe", "centerline")[0]?.distance, 0)

  const clearGrad = SVG({
    size: 20,
    children: [
      element("defs", {
        children: element("linearGradient", {
          id: "empty",
          children: [
            element("stop", { offset: 0, "stop-color": "black", "stop-opacity": 0 }),
            element("stop", { offset: 1, "stop-color": "black", "stop-opacity": 0 }),
          ],
        }),
      }),
      element("rect", { id: "r", width: 10, height: 10, fill: "url(#empty)" }),
    ],
  })
  const gScene = Scene(clearGrad)
  const rect = gScene.select("#r")[0]
  assert.equal(rect?.boundsKind.ink, "analytic")
  assert.equal(rect?.inkBounds, null)
  assert.deepEqual(gScene.clearance("#r", "trim", "ink"), [null])
  assert.equal(
    verify({ params: {}, style: {}, rules: {}, scene: gScene }, { checks: [noFill()] }).findings[0]?.status,
    "pass",
  )

  const opaqueGrad = SVG({
    size: 20,
    children: [
      element("defs", {
        children: element("linearGradient", {
          id: "solid",
          children: [
            element("stop", { offset: 0, "stop-color": "black" }),
            element("stop", { offset: 1, "stop-color": "navy" }),
          ],
        }),
      }),
      element("rect", { id: "r", width: 10, height: 10, fill: "url(#solid)" }),
    ],
  })
  const oScene = Scene(opaqueGrad)
  assert.equal(oScene.select("#r")[0]?.boundsKind.ink, "analytic")
  assert.equal(
    verify({ params: {}, style: {}, rules: {}, scene: oScene }, { checks: [noFill()] }).findings[0]?.status,
    "fail",
  )
})

test("patternTransform and gradientTransform accept builders and reject invalid strings", () => {
  const pivot = Rotate(45, { x: 10, y: 10 })
  const matrixTuple = G.rotate(45, 10, 10)
  const valid = SVG({
    size: 20,
    children: [
      element("defs", {
        children: [
          element("pattern", { id: "p", width: 4, height: 4, patternTransform: pivot }),
          element("linearGradient", {
            id: "g",
            gradientTransform: matrixTuple,
            children: element("stop", { offset: 0, "stop-color": "red" }),
          }),
        ],
      }),
      element("rect", { width: 10, height: 10, fill: "url(#g)" }),
    ],
  })
  const out = exportSVG(valid)
  assert.match(out, /patternTransform="rotate\(45 10 10\)"/)
  assert.match(out, /gradientTransform="matrix\(/)
  for (const bad of [
    element("g", { transform: "misprint(45)" }),
    element("pattern", { id: "p", width: 4, height: 4, patternTransform: "misprint(45)" }),
    element("linearGradient", { id: "g", gradientTransform: "misprint(45)" }),
    element("radialGradient", { id: "r", gradientTransform: "misprint(45)" }),
  ]) {
    assert.throws(() => exportSVG(SVG({ size: 20, children: bad })), /Invalid SVG transform/)
  }
})

test("inputCheck exposes evaluate without running checks on direct Drawing calls", () => {
  let runs = 0
  const check = inputCheck("positive", "Keep positive", ({ w }: { w: number }) => {
    runs++
    return { status: w > 0 ? "pass" : "fail", targets: [], measured: { value: w, unit: "mm" }, detail: "Width" }
  })
  assert.equal(check.evaluate({ w: 2 }).status, "pass")
  assert.equal(runs, 1)
  const drawing = SVG({ size: 20, params: { w: mm(2) }, checks: [check] }, ({ w }) =>
    element("rect", { width: w, height: 2 }),
  )
  drawing()
  assert.equal(runs, 1)
  verify({ params: { w: 2 }, style: {}, rules: {}, scene: Scene(drawing()) }, { checks: drawing.checks })
  assert.equal(runs, 2)
})

test("Deferred auto Tile.X inherits placement source without overwriting child source", () => {
  const dot = jsxDEV("circle", { r: 2 }, undefined, false, { fileName: "part.svgx", lineNumber: 4, columnNumber: 2 })
  const tiled = jsxDEV(
    Tile.X,
    { span: 20, size: "auto", gap: 2, def: "dot", id: ({ col }: { col: number }) => `d-${col}`, children: dot },
    undefined,
    false,
    { fileName: "layout.svgx", lineNumber: 12, columnNumber: 3 },
  )
  const scene = Scene(SVG({ size: 30, children: tiled }))
  assert.deepEqual(scene.select("#d-1")[0]?.source, { file: "layout.svgx", line: 12, column: 3 })
  assert.deepEqual(scene.select("#d-1/#dot/circle")[0]?.source, { file: "part.svgx", line: 4, column: 2 })
})

test("Geometric stroke locks propagate across use references and block style overrides", () => {
  const locked = withStyles(
    SVG({
      size: 20,
      children: [
        element("defs", { children: element("circle", { id: "tpl", r: 4 }) }),
        element("g", { "stroke-width": geometric(2), children: element("use", { href: "#tpl" }) }),
      ],
    }),
    { rules: { "#tpl": { strokeWidth: 5 } } },
  )
  assert.throws(() => exportSVG(locked), /geometric/i)
})

test("decodePaintRules rejects invalid selectors and JSX runtimes accept source metadata", () => {
  assert.throws(() => decodePaintRules({ "#./foo": { fill: "red" } }), TypeError)
  const devNode = jsxDEV("circle", { id: "dev", r: 2 }, undefined, false, {
    fileName: "a.svgx",
    lineNumber: 3,
    columnNumber: 4,
  })
  const propNode = jsxDEV("circle", {
    id: "prop",
    r: 2,
    __source: { fileName: "b.svgx", lineNumber: 7, columnNumber: 2 },
  })
  const prodNode = jsx("circle", {
    id: "prod",
    r: 2,
    __source: { fileName: "c.svgx", lineNumber: 1, columnNumber: 1 },
    __self: {},
  })
  const doc = SVG({ size: 20, children: [devNode, propNode, prodNode] })
  const scene = Scene(doc)
  assert.deepEqual(scene.select("#dev")[0]?.source, { file: "a.svgx", line: 3, column: 4 })
  assert.deepEqual(scene.select("#prop")[0]?.source, { file: "b.svgx", line: 7, column: 2 })
  const svg = exportSVG(doc)
  assert.doesNotMatch(svg, /__source|__self/)
})

test("format preserves style blocks nested inside xml:space preserve without stray spaces", () => {
  const doc = withStyles(
    SVG({
      size: 20,
      "xml:space": "preserve",
      children: element("rect", { class: "a", width: 5, height: 5 }),
    }),
    { rules: { ".a": { fill: "red" } } },
  )
  const out = exportSVG(doc)
  assert.match(out, /<style>[\s\S]*\.a \{[\s\S]*fill: red;[\s\S]*\}<\/style>/)
  assert.doesNotMatch(out, / {2}<style>| {2}<\/style>/)
})

test("Geometry guards reject 1-node closed removal, isolate parallelogram origin, and validate pitch basis", () => {
  const two = G.path({ x: 0, y: 0 }).line({ x: 10, y: 0 }).close()
  assert.throws(() => two.remove(0), RangeError)

  const origin = { x: 1, y: 2 }
  const shape = G.parallelogram(origin, { length: 10, angle: 0 }, { length: 5, angle: 90 })
  origin.x = 99
  assert.equal(shape.points[0]?.x, 1)

  assert.throws(
    () =>
      G.pitch(
        [
          { from: { x: 0, y: 0 }, to: { x: 10, y: 0 } },
          { from: { x: 0, y: 5 }, to: { x: 10, y: 5 } },
        ],
        // @ts-expect-error -- verify runtime rejection of an invalid pitch basis
        "diagonal",
      ),
    TypeError,
  )
})

test("Grid halves and border getters memoize their line collections", () => {
  const grid = Grid(Canvas({ width: 40, height: 40 }).inner, 5, 2)
  assert.equal(grid.halves, grid.halves)
  assert.equal(grid.border, grid.border)
})

test("exportProof rejects a root filter", () => {
  const doc = SVG({
    size: 40,
    filter: "drop-shadow(1px 1px 0px rgba(0, 0, 0, 1))",
    children: element("rect", { x: 10, y: 10, width: 10, height: 10 }),
  })
  const review = preRender(doc)
  assert.throws(() => exportProof(review, Scene(review).canvas, [], "TEST 0123456789abcdef"), TypeError)
})

test("Omitted pattern dimensions contribute no ink and Scene nodes are frozen", () => {
  const doc = SVG({
    size: 20,
    children: [
      element("defs", {
        children: element("pattern", {
          id: "emptyPat",
          children: element("rect", { width: 4, height: 4, fill: "black" }),
        }),
      }),
      element("rect", { id: "target", width: 10, height: 10, fill: "url(#emptyPat)" }),
    ],
  })
  const scene = Scene(doc)
  const target = scene.select("#target")[0]
  assert.ok(target)
  assert.equal(target.boundsKind.ink, "analytic")
  assert.equal(target.inkBounds, null)
  assert.equal(Object.isFrozen(scene.nodes), true)
  assert.equal(Object.isFrozen(target), true)
})

test("Dynamic SVG unit resolution skips sheet option callbacks", () => {
  const seen: string[] = []
  let widthInPx = 0
  const doc = SVG(
    {
      params: { w: mm(20) },
      unit: () => "px",
      size: (p) => {
        widthInPx = p.w
        seen.push("size:" + p.w)
        return [p.w, p.w]
      },
      margin: (p) => {
        seen.push("margin:" + p.w)
        return 1
      },
      bleed: (p) => {
        seen.push("bleed:" + p.w)
        return 0
      },
    },
    (p) => element("rect", { width: p.w, height: 5 }),
  )
  doc()
  assert.equal(seen.length, 3)
  assert.ok(Math.abs(widthInPx - (20 * 96) / 25.4) < 1e-6)
})

test("text preserves range and param.paper accepts preset names", () => {
  assert.deepEqual(text("hi", [1, 5]).range, [1, 5])
  const p = param.paper("a4", ["a4", "a5"])
  const label = (sheet: typeof p.default) => (typeof sheet === "string" ? sheet : sheet.name)
  assert.equal(label(p.default), "a4")
  assert.deepEqual(p.choices?.map(label), ["a4", "a5"])
  assert.equal(label(resolveParams({ sheet: p }, { sheet: "a5" }).sheet), "a5")
})

test("repair consults setChecks when scoring whole-set improves", async () => {
  let improvedCalls = 0
  const setCheck = {
    id: "whole",
    title: "Whole-set spacing",
    scope: "matrix" as const,
    run: () => ({ status: "fail" as const, targets: [], measured: { value: 2, unit: "mm" }, detail: "Gap" }),
    improves: (before: { readonly value: unknown }, after: { readonly value: unknown }) => {
      improvedCalls++
      return Number(after.value) > Number(before.value)
    },
  }
  const provenance = {
    matrix: "m.svgx",
    variantId: "c1",
    renderOrderIndex: 0,
    sourceSha256: "a".repeat(64),
    inputsSha256: "b".repeat(64),
    geometryHash: "c".repeat(64),
    styleHash: "d".repeat(64),
    sumiVersion: "0.1.0",
  }
  const firstCell = { id: "c1", checks: [], findings: [], provenance }
  const setFinding = {
    id: "f1",
    checkId: "whole",
    scope: "matrix" as const,
    title: "Whole-set spacing",
    status: "fail" as const,
    targets: ["c1#r"],
    measured: { value: 2, unit: "mm" },
    detail: "Too tight",
    suggest: [{ label: "Widen", safe: false, patch: { params: { gap: 4 } } }],
  }
  const initial = {
    cells: [firstCell],
    setChecks: [setCheck],
    setFindings: [setFinding],
    complete: true,
  }
  const outcome = await repair(initial, async () => ({
    ...initial,
    cells: [{ ...firstCell, provenance: { ...provenance, inputsSha256: "e".repeat(64) } }],
    setFindings: [{ ...setFinding, measured: { value: 4, unit: "mm" } }],
  }))
  assert.equal(outcome.patched, true)
  assert.ok(improvedCalls >= 1)
})
