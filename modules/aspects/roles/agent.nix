# AI Agent Role: headless-ready LLM coding agents, MCP servers, Collie crew bridge, and diff/review TUIs
{ den, ... }:
{
  den.aspects.roles.agent = {
    includes = with den.aspects.applications; [
      # AI Coding Agents & Crew Bridge
      dev.ai.llm-agents
      dev.ai.opencode
      dev.ai.pi
      dev.ai.antigravity
      dev.ai.copilot
      dev.ai.mcp
      dev.ai.collie

      # Diff, Review & Markdown Terminal Viewers
      dev.shell.hunk
      dev.shell.lumen
      # dev.shell.leaf
      dev.shell.mdcat
      dev.shell.mermaid
      dev.shell.lazymark
    ];
  };
}
