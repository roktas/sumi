import { resolveStyle, type StyleSchema, type StyleValues } from "./style.js"
import { canonical, decode, dictionary, list, name, type Decoded } from "../core/codec.js"
import type { Document, PaintRules } from "../core/index.js"
import type { Unit } from "../canvas/index.js"
import {
  define,
  exclusionReason,
  isParametric,
  withOverrides,
  type Exclusion,
  type ParametricDrawing,
} from "./drawing.js"
import { isNumericParam, resolveParams, type Inputs, type Schema, type Values } from "./param.js"
import { parameter, patch, validatePaintRules, variantId } from "./schema.js"
import type { Policy, SceneCheck } from "./check.js"
import type { RenderContext } from "./handle/index.js"

type Value = Decoded<typeof parameter>
type Row = Readonly<Record<string, Value | null>> & { readonly profile: string | null }
type Params = Readonly<Record<string, Value>>
type Patch = Decoded<typeof patch>
export type Render<S extends Schema> = (values: Inputs<S>, context: RenderContext<S>) => Document
export type Selection = Readonly<{ params: Params; profile: string | null; style: StyleValues; rules: PaintRules }>
export type Axis<T extends Value = Value> = Readonly<{ values: readonly T[]; candidates: readonly T[] }>
export type ExpandedAxis = Readonly<{
  origin: "values" | "computed"
  values: readonly Value[]
  candidates?: readonly Value[]
}>
export function axis<const T extends Value>(
  values: readonly T[],
  { candidates }: { candidates: readonly T[] },
): Axis<T> {
  return Object.freeze({ values: Object.freeze([...values]), candidates: Object.freeze([...candidates]) })
}

export type Rule<R = Row> = Readonly<{
  id: string
  title?: string
  intent: string
  when?: Partial<R> | ((row: R) => boolean)
  apply: (row: R) => Patch
}>
export function rule<R>(id: string, spec: Omit<Rule<R>, "id">): Rule<R> {
  if (!name(id, "id") || !name(spec.intent, "intent")) throw new TypeError("Expected a Rule ID and intent.")
  return Object.freeze({ ...spec, id })
}

export type ExcludedRow = Readonly<{ row: Row; reason: string }>

type Options<R, D extends Params> = {
  policy?: Policy
  axes?: Readonly<Record<string, readonly Value[] | Axis>>
  sharedSummary?: string
  derive?: (row: R) => D
  exclude?: ((row: R & D) => Exclusion) | readonly ((row: R & D) => Exclusion)[]
  variantId?: (row: R & D) => string
  rules?:
    | readonly Rule<R & D>[]
    | ((rule: (id: string, spec: Omit<Rule<R & D>, "id">) => Rule<R & D>) => readonly Rule<R & D>[])
}
type CollectionDrawing = ((params?: never, options?: never) => Document) &
  Readonly<{
    style: StyleSchema
    params: Schema
    exclude?(values: never): Exclusion
    checks: readonly SceneCheck<never>[]
    profiles: Readonly<Record<string, PaintRules | Readonly<Record<string, unknown>>>>
  }>
type Single<S extends Schema, A extends StyleSchema = StyleSchema> = { kind?: "cartesian"; drawings?: never } & (
  | { drawing: ParametricDrawing<S, A>; params?: never; render?: never; unit?: never }
  | { drawing?: never; params: S; render: Render<S>; unit?: Unit }
)
type Group<S extends Schema> = { drawing?: never; render?: never } & (
  | { kind?: "collection"; params?: never; drawings: Record<string, CollectionDrawing>; unit?: never }
  | { kind: "assembly"; params: S; drawings: Record<string, Render<S>>; unit?: Unit }
)
type ChoicesRow<S extends Schema> = Values<S> & { readonly profile: string | null }
type Kind = "cartesian" | "collection" | "assembly"
export type Cell = Readonly<{
  variantId: string
  renderOrderIndex: number
  row: Row
  params: Schema
  style: StyleSchema
  profiles: ParametricDrawing["profiles"]
  checks: readonly SceneCheck[]
  policy?: Policy
  resolve: (edits?: Patch, saved?: Selection) => Selection
  effectiveRow: (selection: Selection) => Row
  render: (selection: Selection) => Document
}>
type Expansion = Readonly<{
  kind: Kind
  limit: number
  axes: Readonly<Record<string, ExpandedAxis>>
  sharedSummary?: string
  rules: readonly { id: string; title?: string; intent: string; targets: string[] }[]
  cells: readonly Cell[]
  matching: (fields: Readonly<Record<string, Value | null>>) => readonly Cell[]
  explain: (fields?: Readonly<Record<string, Value | null>>) => readonly ExcludedRow[]
}>
export type Matrix = Readonly<{ kind: Kind; policy?: Policy; expand: (limit?: number) => Expansion }>
const matrices = new WeakSet<object>()
export function isMatrix(value: unknown): value is Matrix {
  return typeof value === "object" && value !== null && matrices.has(value)
}

export function matrix<S extends Schema, A extends StyleSchema = StyleSchema, D extends Params = {}>(
  config: Single<S, A> & Options<ChoicesRow<NoInfer<S>>, D>,
): Matrix
export function matrix<S extends Schema, D extends Params = {}>(
  config: Group<S> & { kind: "assembly" } & Options<ChoicesRow<NoInfer<S>> & { readonly part: string }, D>,
): Matrix
export function matrix<D extends Params = {}>(
  config: Group<Schema> & { kind?: "collection" } & Options<Row & { readonly drawing: string }, D>,
): Matrix
export function matrix(
  config:
    | (Single<Schema, StyleSchema> & Options<Row, {}>)
    | (Group<Schema> & { kind: "assembly" } & Options<Row & { readonly part: string }, {}>)
    | (Group<Schema> & { kind?: "collection" } & Options<Row & { readonly drawing: string }, {}>),
): Matrix {
  if ([config.drawing, config.render, config.drawings].filter((v) => v !== undefined).length !== 1)
    throw new TypeError("Expected one Matrix source.")
  const kind = config.kind ?? (config.drawings ? "collection" : "cartesian")
  if (config.drawings ? kind === "cartesian" : kind !== "cartesian") throw new TypeError("Invalid Matrix kind.")
  const sources: [string | null, ParametricDrawing][] = []
  if (config.drawings) {
    for (const [key, value] of Object.entries(config.drawings)) {
      if (!name(key, "key")) throw new TypeError("Expected a drawing or part key.")
      if (config.kind === "assembly" && typeof value === "function")
        sources.push([key, define(config.params, {}, [], {}, config.unit ?? "mm", (p, _, tools) => value(p, tools))])
      else if (kind === "collection" && isParametric(value)) sources.push([key, value])
      else throw new TypeError("Invalid Matrix drawing.")
    }
  } else if (config.render)
    sources.push([
      null,
      define(config.params, {}, [], {}, config.unit ?? "mm", (p, _, tools) => config.render(p, tools)),
    ])
  else if (isParametric(config.drawing)) sources.push([null, config.drawing])
  if (!sources.length) throw new TypeError("Expected at least one Drawing.")
  const result: Matrix = Object.freeze({
    kind,
    ...(config.policy && { policy: config.policy }),
    expand(limit = 10000) {
      if (config.kind === "assembly") return expand(kind, sources, config, limit, (part) => ({ part }))
      if (config.drawings) return expand(kind, sources, config, limit, (key) => ({ drawing: key }))
      return expand(kind, sources, config, limit, () => ({}))
    },
  })
  matrices.add(result)
  return result
}

function unique(values: readonly Value[]): Value[] {
  return [...new Map(values.map((value) => [canonical(value), value])).values()]
}

function freezeValue(value: Value): Value {
  return Array.isArray(value)
    ? Object.freeze([...value])
    : value && typeof value === "object"
      ? Object.freeze({ ...value })
      : value
}

function expand<K extends Record<string, string>>(
  kind: Kind,
  sources: [string | null, ParametricDrawing][],
  config: Options<Row & K, {}>,
  limit: number,
  identity: (key: string) => K,
): Expansion {
  const axes: Record<string, ExpandedAxis> = Object.create(null)
  const keyName = kind === "assembly" ? "part" : "drawing"
  const reserved = ["drawing", "part", "profile"]
  if (!Number.isSafeInteger(limit) || limit < 1) throw new RangeError("Invalid cell limit.")
  let count = sources.length
  const entries = Object.entries(config.axes ?? {}).map(([key, choices]) => {
    const { values, candidates } = "candidates" in choices ? choices : { values: choices, candidates: undefined }
    if (!values.length) throw new TypeError("Empty axis " + key + ".")
    count *= values.length
    return { key, values, candidates }
  })
  if (count > limit) throw new RangeError("Matrix exceeds the cell limit of " + limit + ".")
  for (const [, item] of sources)
    if (reserved.some((key) => Object.hasOwn(item.params, key))) throw new TypeError("Reserved Matrix Param.")
  if (kind !== "cartesian") axes[keyName] = { origin: "computed", values: sources.flatMap(([key]) => key ?? []) }
  for (const { key, values, candidates } of entries) {
    if (!name(key, "axis") || key === "drawing" || key === "part") throw new TypeError("Invalid Matrix axis.")
    const choices = Object.freeze(decode(list(parameter), values).map(freezeValue))
    const selected = new Set(choices.map(canonical))
    if (selected.size !== choices.length) throw new TypeError("Duplicate value in axis " + key + ".")
    function sharedChoices(): readonly Value[] {
      const domains = sources.map(([, item]) => {
        if (key === "profile") return Object.keys(item.profiles)
        const field = item.params[key]
        if (field?.kind === "bool") return [true, false]
        return field?.kind === "enum" || field?.kind === "paper" || isNumericParam(field) ? field.choices : undefined
      })
      const rest = domains.slice(1).map((domain) => new Set(domain?.map(canonical)))
      return (domains[0] ?? []).filter((value) => rest.every((domain) => domain.has(canonical(value))))
    }
    const hints = candidates ?? sharedChoices()
    const extra = unique(decode(list(parameter), hints)).filter((v) => !selected.has(canonical(v)))
    for (const [, item] of sources) {
      for (const value of [...choices, ...extra]) {
        if (key === "profile") {
          if (typeof value !== "string" || !Object.hasOwn(item.profiles, value))
            throw new TypeError("Invalid Matrix Profile.")
        } else resolveParams(item.params, { [key]: value })
      }
    }
    axes[key] = { origin: "values", values, ...(extra.length && { candidates: extra }) }
  }

  const rules = typeof config.rules === "function" ? config.rules(rule) : (config.rules ?? [])
  if (new Set(rules.map(({ id }) => id)).size !== rules.length) throw new TypeError("Duplicate Rule ID.")
  const canonicalWhens = rules.map(({ when }) => {
    if (when === undefined || typeof when === "function") return undefined
    if (typeof when !== "object" || when === null || Array.isArray(when)) throw new TypeError("Invalid Rule condition.")
    return Object.entries(when)
      .filter((entry): entry is [string, Value | null] => entry[1] !== undefined)
      .map(([k, v]) => [k, canonical(v)] as const)
  })
  const reports = rules.map(({ id, title, intent }) => ({
    id,
    ...(title && { title }),
    intent,
    targets: new Array<string>(),
  }))
  const exclude = config.exclude
  const filters = typeof exclude === "function" ? [exclude] : (exclude ?? [])
  function matrixExclusion(row: Row & K): string | undefined {
    for (const filter of filters) {
      const reason = exclusionReason(filter(row), "Excluded Matrix cell.")
      if (reason !== undefined) return reason
    }
    return undefined
  }
  const excludedRows: ExcludedRow[] = []
  const cells: Cell[] = []
  const ids = new Set<string>()
  const computed = new Map<string, Map<string, Value>>()
  for (const [key, item] of sources) {
    function derive(params: Params, profile: string | null): Row & K {
      if (profile !== null && !Object.hasOwn(item.profiles, profile)) throw new TypeError("Unknown Matrix Profile.")
      const row = Object.freeze({ ...params, profile, ...identity(key ?? "") })
      if (!config.derive) return row
      const fields = decode(dictionary(parameter), config.derive(row))
      const frozen: Record<string, Value> = Object.create(null)
      for (const [field, val] of Object.entries(fields)) {
        if (reserved.includes(field) || Object.hasOwn(params, field))
          throw new TypeError("Conflicting axis " + field + ".")
        frozen[field] = freezeValue(val)
      }
      return Object.freeze({ ...row, ...frozen })
    }
    for (let i = 0; i < count / sources.length; i++) {
      let stride = count / sources.length
      const pairs = entries.map(({ key: axisName, values }) => {
        stride /= values.length
        const value = values[Math.floor(i / stride) % values.length]
        if (value === undefined) throw new TypeError("Invalid axis value.")
        return [axisName, value] as const
      })
      const { profile = null, ...selected } = Object.fromEntries(pairs)
      if (profile !== null && typeof profile !== "string") throw new TypeError("Invalid Profile.")
      const params = resolveParams(item.params, selected)
      const row = derive(params, profile)
      const excluded = exclusionReason(item.exclude?.(params), "Excluded Drawing inputs.") ?? matrixExclusion(row)
      if (excluded !== undefined) {
        excludedRows.push(Object.freeze({ row, reason: excluded }))
        continue
      }
      const id = config.variantId
        ? config.variantId(row)
        : key !== null && !entries.length
          ? key
          : encodeURIComponent(canonical([key, ...pairs]))
      if (!variantId(id, "variantId") || ids.has(id)) throw new TypeError("Invalid or duplicate variantId.")
      ids.add(id)
      for (const [field, value] of Object.entries(row)) {
        if (value === null || reserved.includes(field) || Object.hasOwn(params, field)) continue
        let values = computed.get(field)
        if (!values) computed.set(field, (values = new Map()))
        const keyDigest = canonical(value)
        if (!values.has(keyDigest)) values.set(keyDigest, value)
      }
      const matches = rules.filter(({ when }, index) => {
        const expected = canonicalWhens[index]
        const match =
          when === undefined
            ? true
            : typeof when === "function"
              ? when(row)
              : (expected?.every(
                  ([k, v]) => Object.hasOwn(row, k) && row[k] !== undefined && canonical(row[k]) === v,
                ) ?? false)
        if (match) reports[index]?.targets.push(id)
        return match
      })
      cells.push({
        variantId: id,
        renderOrderIndex: cells.length,
        row,
        params: item.params,
        style: item.style,
        profiles: item.profiles,
        checks: item.checks,
        ...(config.policy && { policy: config.policy }),
        effectiveRow(selection) {
          const values = resolveParams(item.params, selection.params)
          const current = derive(values, selection.profile)
          const blocked =
            exclusionReason(item.exclude?.(values), "Excluded Drawing inputs.") ?? matrixExclusion(current)
          if (blocked !== undefined) throw new TypeError(blocked)
          return current
        },
        resolve(edits, saved) {
          let current = row
          let effective: Selection = { params, profile, style: {}, rules: {} }
          function apply(change: Patch) {
            decode(patch, change)
            const nextRules = { ...effective.rules }
            if (change.rules) {
              validatePaintRules(change.rules, 100)
              for (const [selector, block] of Object.entries(change.rules))
                nextRules[selector] = { ...nextRules[selector], ...block }
            }
            const style = change.style
              ? { ...effective.style, ...resolveStyle(item.style, change.style) }
              : effective.style
            const values = resolveParams(item.params, { ...effective.params, ...change.params })
            const next = change.profile === undefined ? effective.profile : change.profile
            current = derive(values, next)
            effective = { params: values, profile: next, style, rules: nextRules }
          }
          if (saved) {
            if (Object.keys(saved.params).length !== Object.keys(params).length)
              throw new TypeError("Expected all saved Params.")
            apply({ params: saved.params, style: saved.style, rules: saved.rules, profile: saved.profile })
          } else for (const entry of matches) apply(entry.apply(current))
          if (edits) apply(edits)
          const blocked =
            exclusionReason(item.exclude?.(effective.params), "Excluded Drawing inputs.") ?? matrixExclusion(current)
          if (blocked !== undefined) throw new TypeError(blocked)
          return effective
        },
        render({ params: values, profile: selectedProfile, style, rules: cellRules }) {
          return withOverrides(
            item(values, {
              ...(selectedProfile !== null && { profile: selectedProfile }),
              ...(Object.keys(style).length && { style }),
            }),
            cellRules,
          )
        },
      })
    }
  }
  if (!cells.length) throw new TypeError("All Matrix cells are excluded.")
  for (const [field, values] of computed) axes[field] = { origin: "computed", values: [...values.values()] }
  return {
    kind,
    limit,
    axes,
    rules: reports,
    cells,
    matching(fields) {
      const pairs = Object.entries(fields)
      return cells.filter(({ row }) => matchesFields(row, pairs))
    },
    explain(fields = {}) {
      const pairs = Object.entries(fields)
      if (!pairs.length) return Object.freeze([...excludedRows])
      return Object.freeze(excludedRows.filter(({ row }) => matchesFields(row, pairs)))
    },
    ...(config.sharedSummary && { sharedSummary: config.sharedSummary }),
  }
}

function matchesFields(row: Row, pairs: readonly [string, Value | null][]): boolean {
  return pairs.every(
    ([k, v]) =>
      v === undefined || (Object.hasOwn(row, k) && row[k] !== undefined && canonical(row[k]) === canonical(v)),
  )
}
