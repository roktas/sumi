import { distance, dot, type Point } from "../../geometry/index.js"
import { clamp, isNumericParam, type Numeric, type Schema, type Values } from "../param.js"

type Variable = { key: string; field: Numeric; value: number }

// A finite difference on each free axis gives the columns of the local Jacobian.
export function vary(
  schema: Schema,
  keys: readonly string[],
  warm: Values<Schema>,
  goal: Point,
  render: (patch: Record<string, number>) => Point,
): Record<string, number> | undefined {
  function variable(key: string): Variable {
    const field = schema[key],
      value = warm[key]
    if (!isNumericParam(field) || typeof value !== "number") throw new TypeError("Expected a numeric Param.")
    return { key, field, value }
  }
  const [a, b] = keys.map(variable)
  if (!a) return
  const intCache = new Map<string, Point>()
  // Repeat and Tile require integral counts even during a continuous Handle trial.
  function evaluate(values: Record<string, number>): Point {
    const cacheKey = keys.map((k) => values[k]).join(",")
    const cached = intCache.get(cacheKey)
    if (cached) return cached
    try {
      const point = render(values)
      if (keys.every((k) => schema[k]?.kind !== "int" || Number.isInteger(values[k]))) intCache.set(cacheKey, point)
      return point
    } catch (error) {
      if (!(error instanceof RangeError)) throw error
      const key = keys.find((k) => schema[k]?.kind === "int" && !Number.isInteger(values[k]))
      if (!key) throw error
      const value = values[key]!
      const low = Math.floor(value)
      let p: Point | undefined
      let q: Point | undefined
      try {
        p = evaluate({ ...values, [key]: low })
      } catch (err) {
        if (!(err instanceof RangeError)) throw err
      }
      try {
        q = evaluate({ ...values, [key]: low + 1 })
      } catch (err) {
        if (!(err instanceof RangeError)) throw err
      }
      if (p && q) return { x: p.x + (q.x - p.x) * (value - low), y: p.y + (q.y - p.y) * (value - low) }
      if (p) return p
      if (q) return q
      throw error
    }
  }
  let patch = { [a.key]: a.value, ...(b && { [b.key]: b.value }) }
  let pos = evaluate(patch)
  const initialGap = distance(goal, pos)
  let bestPatch = patch
  let bestGap = initialGap
  function slope(axis: Variable): Point {
    const { field, key, value } = axis
    const h = Math.max(1, Math.abs(value)) * 1e-5
    const left = clamp(value - h, field),
      right = clamp(value + h, field)
    if (right === left) return { x: 0, y: 0 }
    const p = left === value ? pos : evaluate({ ...patch, [key]: left })
    const q = right === value ? pos : evaluate({ ...patch, [key]: right })
    return { x: (q.x - p.x) / (right - left), y: (q.y - p.y) / (right - left) }
  }
  let damping = 1e-6
  let slopes: readonly [Point, Point] | undefined
  for (let i = 0; i < 32; i++) {
    const error = { x: goal.x - pos.x, y: goal.y - pos.y }
    const gap = distance(goal, pos)
    if (gap <= Number.EPSILON * Math.max(1, Math.abs(goal.x), Math.abs(goal.y))) return patch
    const [u, v] = (slopes ??= [slope(a), b ? slope(b) : { x: 0, y: 0 }])
    const aa = dot(u, u),
      bb = dot(v, v),
      ab = dot(u, v)
    if (!(aa + bb > 0)) return bestGap < initialGap ? bestPatch : undefined
    const lambda = damping * Math.max(aa, bb)
    const x = dot(u, error),
      y = dot(v, error)
    let dx = 0,
      dy = 0
    if (!b) {
      dx = x / (aa + lambda)
    } else {
      const det = (aa + lambda) * (bb + lambda) - ab * ab
      if (!(det > 0)) return bestGap < initialGap ? bestPatch : undefined
      dx = ((bb + lambda) * x - ab * y) / det
      dy = ((aa + lambda) * y - ab * x) / det
      // At a bound, solve the remaining free axis again with the constrained displacement.
      const ax = clamp(a.value + dx, a.field)
      if (ax !== a.value + dx) dy = (y - ab * (ax - a.value)) / (bb + lambda)
      const by = clamp(b.value + dy, b.field)
      if (by !== b.value + dy) dx = (x - ab * (by - b.value)) / (aa + lambda)
      const ax2 = clamp(a.value + dx, a.field)
      if (ax2 !== ax) dy = (y - ab * (ax2 - a.value)) / (bb + lambda)
    }
    const next = clamp(a.value + dx, a.field)
    const other = b ? clamp(b.value + dy, b.field) : undefined
    if (next === a.value && other === b?.value) return bestGap < initialGap ? bestPatch : undefined
    const candidate = { ...patch, [a.key]: next }
    if (b && other !== undefined) candidate[b.key] = other
    const trial = evaluate(candidate)
    const trialGap = distance(goal, trial)
    if (trialGap < gap) {
      pos = trial
      a.value = next
      if (b && other !== undefined) b.value = other
      patch = candidate
      if (trialGap < bestGap) {
        bestGap = trialGap
        bestPatch = candidate
      }
      slopes = undefined
      damping = Math.max(1e-12, damping / 4)
    } else if (Math.hypot(next - a.value, (other ?? 0) - (b?.value ?? 0)) < 1e-10)
      return bestGap < initialGap ? bestPatch : undefined
    else damping *= 10
  }
  return bestGap < initialGap ? bestPatch : undefined
}
