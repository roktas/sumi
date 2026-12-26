import { existsSync } from "node:fs"
import { dirname, resolve } from "node:path"
import { Scene, type PreRender, type Provenance, type Variant } from "@elifba/sumi"
import type { Side } from "@elifba/sumi/audit"
import { decodeScene } from "@elifba/sumi/wire"
import { decodeBaseline } from "./baseline.js"
import { checkVersion, detail, Failure } from "./error.js"
import type { Sources } from "./loader/resolve.js"
import type { Options } from "./parse.js"
import { prepare, reopen } from "./prepare.js"
import { readJSON, variant } from "./variant.js"

type Current = { provenance: Provenance | null; saved?: Variant }
export function side({ tree, provenance: prov, saved }: Current & { tree: PreRender }): Side & Current {
  return { snapshot: Scene(tree).snapshot(prov ?? {}), provenance: prov, ...(saved && { saved }) }
}

export async function baseline<T>(
  options: Options,
  files: Sources,
  saved: Variant | undefined,
  read: (input: string, files: Sources, root?: string) => Promise<T>,
) {
  const path = options.baseline
  if (path?.startsWith("git:")) {
    const { revision } = await import("./loader/git.js")
    const entry = saved
      ? resolve(dirname(options.input), "matrix" in saved ? saved.matrix : saved.drawing)
      : options.input
    return revision(entry, path.slice(4), (file, root) => read(file, new Map(), root))
  }
  if (!path || !existsSync(path)) throw new Failure("missing-baseline", "Cannot find the reference document.")
  return read(path, files)
}

export function referenceOptions(options: Options, input: string): Options {
  const { variantId: _id, style: _style, ...rest } = options
  return { ...rest, input, profile: undefined, params: {}, output: undefined, precision: undefined }
}

export async function reference(options: Options, version: string, files: Sources, current: Current): Promise<Side> {
  return baseline(options, files, current.saved, async (input, sources, root) => {
    const base = referenceOptions(options, input)
    if (root && !current.provenance) return side(await reopen(base))
    let saved = root ? current.saved : undefined
    if (/\.json$/i.test(input)) {
      const data = readJSON(input, sources)
      try {
        checkVersion(data, "baseline")
        checkVersion(data, "scene")
        if (data && typeof data === "object" && "schemaVersion" in data) {
          if (data.schemaVersion === "sumi.baseline/1") return decodeBaseline(data)
          if (data.schemaVersion === "sumi.scene/1") return { snapshot: decodeScene(data), provenance: null }
        }
        saved = variant(data)
      } catch (error) {
        if (error instanceof Failure) throw error
        throw new Failure("invalid-input", detail(error))
      }
    }
    const source = /\.svg$/i.test(input)
      ? await reopen(base)
      : await prepare(base, version, undefined, {
          ...(current.provenance && "matrix" in current.provenance && { cellId: current.provenance.variantId }),
          ...(saved && { saved }),
          ...(root && { root }),
        })
    for (const [path, digest] of source.files) sources.set(path, digest)
    return side(source)
  })
}
