import { parse } from "@babel/parser"
function stringLiteral(
  value: unknown,
): value is { type: "StringLiteral"; value: string; start?: number | null; end?: number | null } {
  return (
    !!value &&
    typeof value === "object" &&
    "type" in value &&
    value.type === "StringLiteral" &&
    "value" in value &&
    typeof value.value === "string"
  )
}
function locStart(node: object): { line: number; column: number } | undefined {
  if (!("loc" in node) || !node.loc || typeof node.loc !== "object" || !("start" in node.loc)) return undefined
  const start = node.loc.start
  if (
    !start ||
    typeof start !== "object" ||
    !("line" in start) ||
    !("column" in start) ||
    typeof start.line !== "number" ||
    typeof start.column !== "number"
  )
    return undefined
  return { line: start.line, column: start.column }
}

function program(code: string) {
  return parse(code, { sourceType: "module", createImportExpressions: true, plugins: ["typescript", "jsx"] }).program
}

// A line such as <SVG ...> can continue a preceding initializer as a comparison.
// Accept the boundary only if the result parses as a final top-level JSX expression.
export function separate(code: string) {
  try {
    return { input: code, program: program(code) }
  } catch (error) {
    if (!(error instanceof SyntaxError)) throw error
    // Only the last complete statement before the parse error can precede the final JSX.
    const end = "pos" in error && typeof error.pos === "number" ? error.pos : code.length
    const lines = [...code.matchAll(/\n[ \t]*(?=<(?:[\p{ID_Start}_$]|>))/gu)]
    for (const match of lines
      .filter((line) => line.index < end)
      .toSorted((a, b) => end - a.index - (end - b.index) || a[0].length - b[0].length)
      .slice(0, 8)) {
      const split = match.index + match[0].length
      try {
        const prefix = program(code.slice(0, split))
        const previous = prefix.body.at(-1)?.end ?? prefix.directives.at(-1)?.end
        if (!previous) continue
        const input = code.slice(0, previous) + ";" + code.slice(previous)
        const parsed = program(input)
        const last = parsed.body.at(-1)
        if (
          last?.type === "ExpressionStatement" &&
          last.start === split + 1 &&
          (last.expression.type === "JSXElement" || last.expression.type === "JSXFragment")
        )
          return { input, program: parsed }
      } catch (candidate) {
        if (!(candidate instanceof SyntaxError)) throw candidate
      }
    }
    throw error
  }
}

function strip(code: string) {
  return code.replace(/^#![^\r\n]*/, (line) => " ".repeat(line.length))
}

function isAstNode(value: unknown): value is object {
  return typeof value === "object" && value !== null && "type" in value && typeof value.type === "string"
}

function visit(nodes: readonly object[], callback: (node: object) => void) {
  const stack: object[] = [...nodes]
  while (stack.length) {
    const node = stack.pop()
    if (!node) continue
    callback(node)
    for (const value of Object.values(node)) {
      if (Array.isArray(value)) {
        for (const child of value) if (isAstNode(child)) stack.push(child)
      } else if (isAstNode(value)) stack.push(value)
    }
  }
}

export function project(code: string, runtime = false, resolve?: (name: string) => string, file?: string) {
  if (runtime) code = strip(code)
  const {
    input,
    program: { body, directives, interpreter },
  } = file && !resolve ? { input: code, program: program(code) } : separate(code)
  let text = ""
  let cursor = 0
  const mappings: number[][] = []
  const edits: [number, string][] = []
  function insert(at: number, addition: string) {
    edits.push([at, addition])
  }
  function finish() {
    insert(code.length, "")
    for (const [at, addition] of edits.toSorted(([a], [b]) => a - b)) {
      const length = at - cursor
      if (length) mappings.push([text.length, length, cursor, length, 0])
      text += code.slice(cursor, at) + addition
      cursor = at
    }
    return { text, mappings, finish: undefined }
  }
  const last = body.at(-1)
  const offset = input.length - code.length
  const original = (at: number) => (at >= (last?.start ?? Infinity) ? at - offset : at)
  if (file || resolve)
    visit(body, (node) => {
      const nodeType = "type" in node && typeof node.type === "string" ? node.type : ""
      if (file && nodeType === "JSXOpeningElement") {
        const start = locStart(node)
        const end = "end" in node && typeof node.end === "number" ? node.end : undefined
        if (start && end !== undefined) {
          // Capture authored columns before Bun adds its JSX pragma and the implicit export.
          const position = { fileName: file, lineNumber: start.line, columnNumber: start.column + 1 }
          const selfClosing = "selfClosing" in node && node.selfClosing === true
          insert(original(end) - (selfClosing ? 2 : 1), " __source={" + JSON.stringify(position) + "}")
        }
      }
      const raw =
        "source" in node && stringLiteral(node.source)
          ? node.source
          : nodeType === "TSImportType" && "argument" in node && stringLiteral(node.argument)
            ? node.argument
            : undefined
      if (resolve && raw) {
        const { value, start, end } = raw
        const path = resolve(value)
        if (path === value || start == null || end == null) return
        // Keep the original module name selectable in the editor.
        const index = path.indexOf(value)
        if (index < 0) throw new TypeError("The mapped path must contain the original module name.")
        if (index) insert(original(start) + 1, path.slice(0, index))
        insert(original(end) - 1, path.slice(index + value.length))
      }
    })
  if (
    (file && !resolve) ||
    last?.type !== "ExpressionStatement" ||
    last.start == null ||
    last.end == null ||
    body.some(
      (node) =>
        node.type === "ExportDefaultDeclaration" ||
        (node.type === "ExportNamedDeclaration" &&
          node.specifiers.some(({ exported }) => ("name" in exported ? exported.name : exported.value) === "default")),
    )
  ) {
    if (input !== code) throw new SyntaxError("Use one default Drawing per SVGX file.")
    return finish()
  }
  // Start before the newline to preserve JSX line and column positions.
  const start = body.at(-2)?.end ?? directives.at(-1)?.end ?? (interpreter ? last.start : 0)
  const end = input[last.end - 1] === ";" ? last.end - 1 : last.end
  const head = start - offset
  // For a same-line expression, let OXC capture the original columns before adding the export.
  if (runtime && !code.slice(head, last.start - offset).includes("\n")) {
    return { text: code, mappings: [], finish: script }
  }
  insert(head, (head ? ";" : "") + "export default (")
  insert(end - offset, ")")
  return finish()
}

export function script(code: string, resolve?: (name: string) => string, file?: string): string {
  return project(strip(code), false, resolve, file).text
}
