# SSH Client Aspect
{
  den.aspects.applications.dev.security.ssh = {
    homeManager = {
      programs.ssh = {
        enable = true;

        settings."*" = {
          identityFile = [
            "~/.ssh/mac_mkra_dev"
            "~/.ssh/id_ed25519"
          ];
        };

        enableDefaultConfig = false;
      };
    };
  };
}
