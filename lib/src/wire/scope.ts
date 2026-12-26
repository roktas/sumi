import { canonical, finite, name, object, oneOf, type Decoded, type Guard } from "../core/codec.js"
import { path as resourcePath, variantId } from "../matrix/schema.js"

const drawing = object({ drawing: resourcePath })
const matrix = object({ matrix: resourcePath }, { variantId })
const svg = object({ svg: resourcePath })
type Target = Decoded<typeof drawing> | Decoded<typeof matrix> | Decoded<typeof svg>
export const target: Guard<Target> = (value, key, diagnose): value is Target => {
  if (typeof value !== "object" || value === null) return false
  if (Object.hasOwn(value, "matrix")) return matrix(value, key, diagnose)
  return Object.hasOwn(value, "svg") ? svg(value, key, diagnose) : drawing(value, key, diagnose)
}

export const positive: Guard<number> = (value, path): value is number => finite(value, path) && value > 0
export const point = object({ x: finite, y: finite })
export const region = { x: finite, y: finite, width: positive, height: positive }
export const side = oneOf("A", "B")
export const scope = { surface: oneOf("single", "matrix", "diff", "pinboard"), revision: name }
export const location = { target, side }
const context = object(scope, location)
export type Scope = Decoded<typeof context>

export function validateScope(packet: Scope, active?: Scope) {
  if ((packet.surface === "diff") !== (packet.side !== undefined))
    throw new TypeError("Specify a side only for a Diff and always include it there.")
  if (packet.surface === "diff" && !packet.target) throw new TypeError("Missing Diff target.")
  if (packet.surface === "matrix" && (!packet.target || !("matrix" in packet.target)))
    throw new TypeError("Missing Matrix target.")
  if (packet.surface === "single" && packet.target && "matrix" in packet.target && !packet.target.variantId)
    throw new TypeError("A single surface needs one Matrix cell.")
  if (
    active &&
    (packet.revision !== active.revision ||
      packet.surface !== active.surface ||
      packet.side !== active.side ||
      canonical(packet.target ?? null) !== canonical(active.target ?? null))
  )
    throw new TypeError("Stale revision or mismatched target.")
}

export function distinct(keys: readonly string[], label: string) {
  if (new Set(keys).size !== keys.length) throw new TypeError("Duplicate " + label + ".")
}
