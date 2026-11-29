import { tool } from "@opencode-ai/plugin"
import path from "path"

const HIRING_AGENT_DIR = path.join(
  Bun.env.HOME || "/Users/visharad",
  "Developer/hiring-agent",
)

export default tool({
  description:
    "Evaluate a resume PDF using the hiring-agent evaluator. Scores open source, self-projects, production experience, and technical skills. Returns structured evaluation with scores, bonus points, deductions, strengths, and areas for improvement.",
  args: {
    pdfPath: tool.schema
      .string()
      .describe("Absolute path to the resume PDF file to evaluate"),
  },
  async execute(args) {
    const python = path.join(HIRING_AGENT_DIR, ".venv/bin/python3")
    const script = path.join(HIRING_AGENT_DIR, "run_evaluator.py")

    const result = await Bun.$`${python} ${script} ${args.pdfPath}`.text()

    try {
      const parsed = JSON.parse(result.trim())
      if (parsed.error) {
        return `Error: ${parsed.error}`
      }

      let output = `## Resume Evaluation: ${parsed.candidate_name}\n\n`

      if (parsed.scores) {
        const cats = parsed.scores
        const total =
          (cats.open_source?.score || 0) +
          (cats.self_projects?.score || 0) +
          (cats.production?.score || 0) +
          (cats.technical_skills?.score || 0)
        const maxTotal =
          (cats.open_source?.max || 0) +
          (cats.self_projects?.max || 0) +
          (cats.production?.max || 0) +
          (cats.technical_skills?.max || 0)

        output += `**Overall Score:** ${total}/${maxTotal}\n\n`
        output += "### Category Scores\n\n"
        output += `| Category | Score | Max | Evidence |\n|----------|-------|-----|----------|\n`
        for (const [key, val] of Object.entries(cats)) {
          const v = val as { score: number; max: number; evidence: string }
          output += `| ${key} | ${v.score} | ${v.max} | ${v.evidence} |\n`
        }
        output += "\n"
      }

      if (parsed.bonus_points) {
        output += `**Bonus Points:** ${parsed.bonus_points.total}\n`
        output += `> ${parsed.bonus_points.breakdown}\n\n`
      }

      if (parsed.deductions && parsed.deductions.total > 0) {
        output += `**Deductions:** -${parsed.deductions.total}\n`
        output += `> ${parsed.deductions.reasons}\n\n`
      }

      if (parsed.key_strengths?.length) {
        output += "### Key Strengths\n"
        parsed.key_strengths.forEach((s: string, i: number) => {
          output += `${i + 1}. ${s}\n`
        })
        output += "\n"
      }

      if (parsed.areas_for_improvement?.length) {
        output += "### Areas for Improvement\n"
        parsed.areas_for_improvement.forEach((a: string, i: number) => {
          output += `${i + 1}. ${a}\n`
        })
        output += "\n"
      }

      if (parsed.github_profile) {
        const p = parsed.github_profile
        output += `### GitHub Profile\n`
        output += `- **${p.name || p.username}** (${p.public_repos || 0} repos, ${p.followers || 0} followers)\n`
        if (p.bio) output += `- Bio: ${p.bio}\n`
        output += "\n"
      }

      if (parsed.github_projects?.length) {
        output += "### Top GitHub Projects\n\n"
        parsed.github_projects.forEach(
          (proj: { name?: string; description?: string; stars?: number; project_type?: string }, i: number) => {
            output += `${i + 1}. **${proj.name}** (${proj.project_type || "unknown"}, ⭐${proj.stars || 0})\n`
            if (proj.description) output += `   ${proj.description}\n`
          },
        )
        output += "\n"
      }

      return output
    } catch (e) {
      return `Failed to parse evaluator output: ${e}\nRaw output:\n${result}`
    }
  },
})
