# Web Development Role: Node.js, Bun, Deno, Vite+, web LSPs, SQLite, environment managers, and Podman containers
{ den, ... }:
{
  den.aspects.roles.web = {
    includes = with den.aspects; [
      # Web Runtimes, Package Managers & LSPs
      applications.dev.lang.node

      # Database & Project Environment Tooling
      applications.dev.tools.sqlite
      applications.dev.tools.mise
      applications.dev.tools.devenv

      # Container Runtime
      virtualization.podman
    ];
  };
}
