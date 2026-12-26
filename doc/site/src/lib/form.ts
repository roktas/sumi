import { title } from "./title.ts"

export type FieldMeta = {
  name: string
  kind: string
  default?: unknown
  choices?: readonly unknown[]
  range?: readonly [number, number]
  step?: number
}

export type StyleFieldMeta = {
  name: string
  kind: string
  light: unknown
  dark: unknown
  choices?: readonly unknown[]
  range?: readonly [number, number]
  step?: number
}

export type InputKind = "checkbox" | "select" | "choices" | "color" | "text" | "compound" | "number"

const hexColor = /^#[\da-f]{6}$/i
const segmenter = new Intl.Segmenter()

export function isHexColor(value: unknown): boolean {
  return typeof value === "string" && hexColor.test(value)
}

export function isCompound(field: FieldMeta): boolean {
  return Array.isArray(field.default) && field.kind !== "choices"
}

export function fieldLabel(name: string): string {
  return title(name.replace(/[A-Z]/g, (char) => " " + char.toLowerCase()))
}

export function fieldKey(namespace: "param" | "style", name: string): string {
  return namespace + ":" + name
}

export function choiceValue(option: unknown): string {
  return typeof option === "object" && option !== null ? JSON.stringify(option) : String(option)
}

export function choiceLabel(option: unknown): string {
  if (typeof option === "object" && option !== null && "name" in option) {
    const paper = option as { name?: unknown; width?: unknown; height?: unknown; unit?: unknown }
    if (paper.width !== undefined && paper.height !== undefined && paper.unit !== undefined) {
      return `${String(paper.name)} (${String(paper.width)}×${String(paper.height)} ${String(paper.unit)})`
    }
    return String(paper.name)
  }
  return String(option)
}

export function choiceValues(field: {
  choices?: readonly unknown[]
}): { value: string; label: string; raw: unknown }[] {
  if (!Array.isArray(field.choices)) return []
  return field.choices.map((raw) => ({ value: choiceValue(raw), label: choiceLabel(raw), raw }))
}

export function fieldInputKind(field: Pick<FieldMeta, "kind" | "default" | "choices">, value?: unknown): InputKind {
  if (field.kind === "bool") return "checkbox"
  if (field.kind === "choices") return field.choices?.length ? "choices" : "text"
  if (Array.isArray(field.choices) && field.choices.length > 0) return "select"
  if (field.kind === "choice" || field.kind === "enum") return "text"
  if (field.kind === "paper") return "text"
  if (field.kind === "color") return isHexColor(value ?? field.default) ? "color" : "text"
  if (field.kind === "text" || field.kind === "font") return "text"
  if (isCompound(field as FieldMeta)) return "compound"
  return "number"
}

export type ParseResult =
  | { ok: true; params: Record<string, unknown>; style: Record<string, unknown>; summary: string[] }
  | { ok: false; fieldName: string; message: string }

export function parseForm(
  paramFields: readonly FieldMeta[],
  styleFields: readonly StyleFieldMeta[],
  formData: FormData,
  styleEdits: Readonly<Record<string, string | boolean | number>>,
): ParseResult {
  const params: Record<string, unknown> = {}
  const style: Record<string, unknown> = {}
  const summary: string[] = []

  for (const field of paramFields) {
    const key = fieldKey("param", field.name)
    const label = fieldLabel(field.name)
    const kind = fieldInputKind(field)

    if (kind === "checkbox") {
      const checked = formData.get(key) === "on"
      params[field.name] = checked
      summary.push(field.name + " " + checked)
      continue
    }

    if (kind === "choices") {
      const picked = formData.getAll(key).map(String)
      const allowed = new Set(choiceValues(field).map((item) => item.value))
      if (picked.some((item) => !allowed.has(item))) {
        return { ok: false, fieldName: key, message: label + " contains an invalid choice." }
      }
      params[field.name] = picked
      summary.push(field.name + " [" + picked.join(", ") + "]")
      continue
    }

    if (kind === "select") {
      const raw = String(formData.get(key) ?? "")
      const match = choiceValues(field).find((item) => item.value === raw)
      if (!match) {
        return { ok: false, fieldName: key, message: label + " must match one of the listed choices." }
      }
      params[field.name] = match.raw
      summary.push(field.name + " " + match.label)
      continue
    }

    if (field.kind === "paper") {
      const raw = String(formData.get(key) ?? "").trim()
      if (!raw) return { ok: false, fieldName: key, message: label + " is required." }
      if (raw.startsWith("{")) {
        try {
          params[field.name] = JSON.parse(raw)
        } catch {
          return { ok: false, fieldName: key, message: label + " must be a valid paper name or JSON object." }
        }
      } else {
        params[field.name] = raw
      }
      summary.push(field.name + " " + raw)
      continue
    }

    if (field.kind === "text" || field.kind === "font" || field.kind === "color") {
      const raw = String(formData.get(key) ?? "")
      if (field.kind === "text" && field.range) {
        const length = Array.from(segmenter.segment(raw)).length
        if (length < field.range[0] || length > field.range[1]) {
          return {
            ok: false,
            fieldName: key,
            message: label + " must be " + field.range[0] + " to " + field.range[1] + " characters.",
          }
        }
      }
      params[field.name] = raw
      summary.push(field.name + " " + raw)
      continue
    }

    if (kind === "compound") {
      const raw = String(formData.get(key) ?? "").trim()
      if (!raw && field.kind === "numbers") {
        params[field.name] = []
        summary.push(field.name + " []")
        continue
      }
      const nums = raw ? raw.split(",").map((part) => Number(part.trim())) : []
      if (!nums.length || nums.some((n) => !Number.isFinite(n))) {
        return { ok: false, fieldName: key, message: label + " must be comma-separated numbers." }
      }
      params[field.name] = nums
      summary.push(field.name + " [" + nums.join(", ") + "]")
      continue
    }

    const entry = formData.get(key)
    const raw = entry === null ? "" : String(entry).trim()
    const value = Number(raw)
    const range = field.range
    if (
      !raw ||
      !Number.isFinite(value) ||
      (field.kind === "int" && !Number.isInteger(value)) ||
      (range && (value < range[0] || value > range[1]))
    ) {
      return {
        ok: false,
        fieldName: key,
        message:
          label +
          " must be " +
          (field.kind === "int" ? "a whole number" : "a number") +
          (range ? " from " + range.join(" to ") : "") +
          ".",
      }
    }
    params[field.name] = value
    summary.push(field.name + " " + value)
  }

  for (const field of styleFields) {
    if (!Object.hasOwn(styleEdits, field.name)) continue
    const value = styleEdits[field.name]
    const key = fieldKey("style", field.name)
    if (typeof value === "number" && !Number.isFinite(value)) {
      return { ok: false, fieldName: key, message: fieldLabel(field.name) + " must be a finite number." }
    }
    style[field.name] = value
    summary.push(field.name + " " + String(value))
  }

  return { ok: true, params, style, summary }
}
