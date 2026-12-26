import { error } from "@sveltejs/kit"
import { guides, sectionId } from "#lib/guides.ts"
import { highlight, json } from "#lib/highlight.ts"
import examples from "#lib/examples.json"
import type { PageServerLoad } from "./$types"

export function entries() {
  return guides.map(({ name }) => ({ topic: name }))
}

export const load: PageServerLoad = ({ params }) => {
  const guide = guides.find((item) => item.name === params.topic)
  if (!guide) error(404, "Unknown guide")
  return {
    ...guide,
    sections: guide.sections.map((part) => ({
      ...part,
      id: sectionId(part),
      tokens:
        part.code && part.language !== "sh"
          ? highlight(part.code, part.language === "json" ? json : undefined)
          : undefined,
      drawing: part.example ? examples.find((item) => item.name === part.example) : undefined,
    })),
  }
}
