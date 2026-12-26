import { project } from "../loader/svgx.js"
import { specifier } from "../loader/resolve.js"

class RPCError extends Error {
  readonly code: number
  constructor(code: number, message: string) {
    super(message)
    this.code = code
  }
}

function respond(method: string, params: unknown) {
  switch (method) {
    case "initialize":
      return { positionEncoding: "utf-16", diagnosticSource: "svgx" }
    case "openProject":
      return {}
    case "closeProject":
      return null
    case "transform": {
      if (!params || typeof params !== "object" || Array.isArray(params))
        throw new RPCError(-32602, "Expected mapper parameters.")
      const { content: text, fileName } = params as { content?: unknown; fileName?: unknown }
      if (typeof text !== "string" || typeof fileName !== "string")
        throw new RPCError(-32602, "Missing SVGX source or file name.")
      try {
        return { extension: ".tsx", ...project(text, false, (name) => specifier(fileName, name)) }
      } catch (error) {
        // Let TypeScript diagnose incomplete input while the author types.
        if (!(error instanceof SyntaxError)) throw error
        return { extension: ".tsx", text, mappings: [[0, text.length, 0, text.length, 0]] }
      }
    }
    default:
      throw new RPCError(-32601, "Unknown mapper method.")
  }
}

// TypeScript frames JSON-RPC messages by byte length, even for UTF-16 mappings.
let pending = Buffer.alloc(0)
for await (const chunk of process.stdin) {
  pending = pending.length ? Buffer.concat([pending, chunk]) : Buffer.from(chunk)
  while (pending.length) {
    const split = pending.indexOf("\r\n\r\n")
    if (split < 0) break
    const length = Number(/(?:^|\r\n)Content-Length:\s*(\d+)(?:\r\n|$)/i.exec(pending.toString("ascii", 0, split))?.[1])
    if (!Number.isSafeInteger(length)) throw new Error("Invalid Content-Length.")
    const end = split + 4 + length
    if (pending.length < end) break
    const body = pending.toString("utf8", split + 4, end)
    pending = end === pending.length ? Buffer.alloc(0) : pending.subarray(end)
    let id: unknown = null
    let message: string
    try {
      const request: unknown = JSON.parse(body)
      if (!request || typeof request !== "object" || Array.isArray(request))
        throw new RPCError(-32600, "Invalid request.")
      const { id: requestId, method, params } = request as { id?: unknown; method?: unknown; params?: unknown }
      if (typeof method !== "string") throw new RPCError(-32600, "Invalid request method.")
      if (requestId === undefined) continue
      id = requestId
      message = JSON.stringify({ jsonrpc: "2.0", id, result: respond(method, params) })
    } catch (error) {
      const code = error instanceof SyntaxError ? -32700 : error instanceof RPCError ? error.code : -32602
      message = JSON.stringify({
        jsonrpc: "2.0",
        id,
        error: { code, message: error instanceof Error ? error.message : "Invalid mapper request." },
      })
    }
    process.stdout.write("Content-Length: " + Buffer.byteLength(message) + "\r\n\r\n" + message)
  }
}
