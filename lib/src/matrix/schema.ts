import {
  decode,
  dictionary,
  digest,
  finite,
  flag,
  index,
  list,
  name,
  nullable,
  object,
  oneOf,
  text,
  type Decoded,
  type Guard,
} from "../core/codec.js"
import { absoluteSelector, declarations } from "../core/style.js"

export const path: Guard<string> = (value, key): value is string =>
  name(value, key) &&
  value.trim() === value &&
  !/^(?:\/|[a-zA-Z]:\/)/.test(value) &&
  !value.includes("\0") &&
  !value.includes("\\")
export const variantId: Guard<string> = (value, key): value is string => name(value, key) && !/[\s#/]/.test(value)
const precision: Guard<number> = (value, key): value is number => index(value, key) && value <= 100
const positive: Guard<number> = (value, key): value is number => finite(value, key) && value > 0
export const customPaper = object({
  width: positive,
  height: positive,
  unit: oneOf("mm", "cm", "in", "pt", "px"),
  name,
})
type Value = number | boolean | string | Decoded<typeof customPaper> | readonly string[] | readonly number[]
export const parameter: Guard<Value> = (value, key, diagnose): value is Value =>
  finite(value, key, diagnose) ||
  flag(value, key, diagnose) ||
  text(value, key, diagnose) ||
  (Array.isArray(value)
    ? (typeof Object.getOwnPropertyDescriptor(value, 0)?.value === "string" ? list(name) : list(finite))(
        value,
        key,
        diagnose,
      )
    : customPaper(value, key, diagnose))
const pattern = oneOf("solid", "dashed", "dotted")
const lengths = list(finite)
type Dash = Decoded<typeof pattern> | readonly number[]
const dash: Guard<Dash> = (value, key, diagnose): value is Dash =>
  pattern(value, key, diagnose) || lengths(value, key, diagnose)
const paint = object(
  {},
  {
    fill: text,
    stroke: text,
    fillOpacity: finite,
    strokeOpacity: finite,
    strokeWidth: finite,
    strokeLinecap: oneOf("butt", "round", "square"),
    strokeLinejoin: oneOf("miter", "round", "bevel"),
    dash,
    opacity: finite,
    visible: flag,
  },
)
const scalar: Guard<number | string | boolean> = (v, k, d): v is number | string | boolean =>
  finite(v, k, d) || text(v, k, d) || flag(v, k, d)

const drawing = { drawing: path }
const cell = { matrix: path, variantId }
const evidence = { inputsSha256: digest, geometryHash: digest, styleHash: digest, sumiVersion: name }
const source = { sourceSha256: digest }
const drawingProvenance = object({ ...drawing, ...evidence }, source)
const cellProvenance = object({ ...cell, ...evidence, renderOrderIndex: index }, source)
export type Provenance = Decoded<typeof drawingProvenance> | Decoded<typeof cellProvenance>

function fromMatrix(value: unknown): boolean {
  return typeof value === "object" && value !== null && Object.hasOwn(value, "matrix")
}
export function decodeProvenance(value: unknown): Provenance {
  return fromMatrix(value) ? decode(cellProvenance, value) : decode(drawingProvenance, value)
}

const rawPatch = object(
  {},
  {
    params: dictionary(parameter),
    profile: nullable(name),
    style: dictionary(scalar),
    rules: dictionary(paint),
  },
)
export const patch: Guard<Decoded<typeof rawPatch>> = (value, key, diagnose): value is Decoded<typeof rawPatch> => {
  if (!rawPatch(value, key, diagnose)) return false
  if (value.rules) validatePaintRules(value.rules, 100)
  return true
}
const fields = {
  schemaVersion: oneOf("sumi.variant/1"),
  precision,
  params: dictionary(parameter),
  profile: nullable(name),
  style: dictionary(scalar),
  rules: dictionary(paint),
}
const single = object({ ...fields, ...drawing, provenance: drawingProvenance })
const member = object({ ...fields, ...cell, provenance: cellProvenance })
export type Variant = Decoded<typeof single> | Decoded<typeof member>

export function decodeVariant(value: unknown): Variant {
  const result = fromMatrix(value) ? decode(member, value) : decode(single, value)
  if (
    "matrix" in result
      ? result.matrix !== result.provenance.matrix || result.variantId !== result.provenance.variantId
      : result.drawing !== result.provenance.drawing
  )
    throw new TypeError("Variant and Provenance sources differ.")
  validatePaintRules(result.rules, result.precision)
  return result
}

export function validatePaintRules(rules: Variant["rules"], digits: number): void {
  for (const [selector, block] of Object.entries(rules)) {
    if (!absoluteSelector(selector)) throw new TypeError("Invalid Variant selector.")
    declarations(block, digits)
  }
}
