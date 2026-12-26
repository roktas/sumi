import { decode, object, type Guard } from "../core/codec.js"
import { colors } from "../core/color.js"
import { paint as validatePaint } from "../core/style.js"
import { reference, type Reference } from "../core/slot.js"
import type { Unit } from "../canvas/index.js"
import { convert, isLength, validateField, type Numeric, type Length } from "./param.js"

function hexByte(value: number): string {
  return Math.round(Math.min(1, Math.max(0, value)) * 255)
    .toString(16)
    .padStart(2, "0")
}

function canonicalHex(r: number, g: number, b: number, a = 1): string {
  const rgb = `#${hexByte(r)}${hexByte(g)}${hexByte(b)}`
  const alpha = hexByte(a)
  return alpha === "ff" ? rgb : rgb + alpha
}

function hslToRgb(h: number, s: number, l: number): [number, number, number] {
  const hue = ((h % 360) + 360) % 360
  const c = (1 - Math.abs(2 * l - 1)) * s
  const x = c * (1 - Math.abs(((hue / 60) % 2) - 1))
  const m = l - c / 2
  const [r, g, b]: [number, number, number] =
    hue < 60
      ? [c, x, 0]
      : hue < 120
        ? [x, c, 0]
        : hue < 180
          ? [0, c, x]
          : hue < 240
            ? [0, x, c]
            : hue < 300
              ? [x, 0, c]
              : [c, 0, x]
  return [r + m, g + m, b + m]
}

function parseColorChannel(s: string | undefined, scale = 1): number {
  if (!s) return 0
  return s.endsWith("%") ? parseFloat(s) / 100 : parseFloat(s) / scale
}

function parseFunctionalColor(value: string): string {
  validatePaint(value)
  const fn = /^(rgb|hsl)a?\(([^()]+)\)$/i.exec(value)
  if (!fn?.[1] || !fn[2]) throw new TypeError(`Unknown color ${value}.`)
  const isHsl = fn[1].toLowerCase() === "hsl"
  const body = fn[2].trim()
  const comma = body.includes(",")
  const [channels, alphaPart] = body.split("/")
  const parts = comma ? body.split(",").map((s) => s.trim()) : (channels?.trim().split(/\s+/) ?? [])
  if (alphaPart !== undefined && !comma) parts.push(alphaPart.trim())
  const a = parts[3] === undefined ? 1 : parseColorChannel(parts[3])
  if (isHsl) {
    const h = parseFloat(parts[0] ?? "0")
    const s = Math.min(1, Math.max(0, parseColorChannel(parts[1])))
    const l = Math.min(1, Math.max(0, parseColorChannel(parts[2])))
    const [r, g, b] = hslToRgb(h, s, l)
    return canonicalHex(r, g, b, a)
  }
  return canonicalHex(
    parseColorChannel(parts[0], 255),
    parseColorChannel(parts[1], 255),
    parseColorChannel(parts[2], 255),
    a,
  )
}

export type Color = Readonly<{ kind: "color"; default: string }>
export function color(value: string): Color {
  if (typeof value !== "string") throw new TypeError("Expected a CSS color.")
  const lower = value.toLowerCase()
  if (lower === "none") return Object.freeze({ kind: "color", default: "none" })
  if (lower === "currentcolor") return Object.freeze({ kind: "color", default: "currentColor" })
  if (lower === "transparent") return Object.freeze({ kind: "color", default: "transparent" })
  const hex = Object.hasOwn(colors, lower) ? colors[lower]?.slice(1) : lower.startsWith("#") ? lower.slice(1) : lower
  if (hex && /^(?:[a-f0-9]{3,4}|[a-f0-9]{6}|[a-f0-9]{8})$/.test(hex)) {
    let full = hex.length <= 4 ? Array.from(hex, (c) => c + c).join("") : hex
    if (full.length === 8 && full.endsWith("ff")) full = full.slice(0, 6)
    return Object.freeze({ kind: "color", default: "#" + full })
  }
  if (/^(?:rgb|hsl)a?\(/i.test(value)) return Object.freeze({ kind: "color", default: parseFunctionalColor(value) })
  throw new TypeError(`Unknown color ${value}.`)
}

type Field = Color | Numeric<Length | "percent" | "num"> | Readonly<{ kind: "bool"; default: boolean }>
export type StyleSchema = Readonly<Record<string, Field>>
export type StyleValues<A extends StyleSchema = StyleSchema> = string extends keyof A
  ? Readonly<Record<string, number | string | boolean>>
  : { readonly [K in keyof A]?: A[K]["default"] }
export type StyleRefs<A extends StyleSchema> = {
  readonly [K in keyof A]: Reference<
    A[K] extends Color
      ? "color"
      : A[K] extends { kind: "bool" }
        ? "visible"
        : A[K] extends Numeric<Length>
          ? "width"
          : "opacity"
  >
}

const check: Guard<string | number | boolean> = (v): v is string | number | boolean =>
  typeof v === "string" || typeof v === "number" || typeof v === "boolean"

export function resolveStyle(fields: StyleSchema, input: unknown): StyleValues {
  const values = decode(object({}, Object.fromEntries(Object.keys(fields).map((k) => [k, check]))), input, "style")
  return Object.freeze(
    Object.fromEntries(
      Object.entries(values).map(([key, value]) => {
        const field = fields[key]
        if (
          !field ||
          !["color", "bool", "mm", "cm", "in", "pt", "px", "num", "percent"].includes(field.kind) ||
          value === undefined
        )
          throw new TypeError("Invalid Style edit.")
        if (field.kind === "color") {
          if (typeof value !== "string") throw new TypeError("Expected a color.")
          return [key, color(value).default]
        }
        if (!validateField(field, value, "style." + key)) throw new RangeError("Invalid Style value.")
        if (
          typeof value === "number" &&
          (value < 0 || (!isLength(field) && value > (field.kind === "percent" ? 100 : 1)))
        )
          throw new RangeError("Invalid Style value.")
        return [key, value]
      }),
    ),
  )
}

export function references<A extends StyleSchema>(fields: A, values: StyleValues, unit: Unit): StyleRefs<A>
export function references(fields: StyleSchema, values: StyleValues, unit: Unit): Readonly<Record<string, object>> {
  return Object.freeze(
    Object.fromEntries(
      Object.entries(fields).map(([key, field]) => {
        const value = values[key] ?? field.default
        if (field.kind === "color") return [key, reference("color", value)]
        if (field.kind === "bool") return [key, reference("visible", value)]
        if (typeof value !== "number") throw new TypeError("Expected a numeric Style value.")
        return [key, reference(isLength(field) ? "width" : "opacity", convert(field, value, unit))]
      }),
    ),
  )
}
