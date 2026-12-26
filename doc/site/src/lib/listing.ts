import type { Token } from "./highlight"

type Format = "svgx" | "light" | "dark"
type EntryData = {
  tokens: Token[]
  svgx: number[]
  light: number[]
  dark: number[]
}

const cached = new Map<string, EntryData>()
const pending = new Map<string, Promise<EntryData>>()

function pick(data: EntryData, format: Format): Token[] {
  return data[format].map((index) => data.tokens[index]!)
}

export function peekListing(name: string, format: Format = "svgx"): Token[] | null {
  const entry = cached.get(name)
  return entry ? pick(entry, format) : null
}

export async function listing(name: string, format: Format = "svgx"): Promise<Token[]> {
  const existing = cached.get(name)
  if (existing) return pick(existing, format)
  let request = pending.get(name)
  if (!request) {
    request = fetch("/listings/" + name + ".json")
      .then((response) => {
        if (!response.ok) throw new Error("Could not load listing for " + name + ".")
        return response.json() as Promise<EntryData>
      })
      .then((data) => {
        cached.set(name, data)
        pending.delete(name)
        return data
      })
      .catch((error) => {
        pending.delete(name)
        throw error
      })
    pending.set(name, request)
  }
  return pick(await request, format)
}
