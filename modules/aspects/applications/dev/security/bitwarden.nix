# Bitwarden & RBW Password Manager Aspect
{ den, ... }:
{
  den.aspects.applications.dev.security.bitwarden = {
    includes = with den.aspects.applications.dev.security.bitwarden; [
      cli
      gui
    ];

    cli = {
      homeManager =
        {
          pkgs,
          user,
          ...
        }:
        {
          home.packages = with pkgs; [
            bitwarden-cli
            bws
            libsecret
            libargon2
            pinentry-all
          ];

          programs.rbw = {
            enable = true;

            settings = {
              email = user.email or "markasena@gmail.com";
            };
          };
        };

      persistHome.directories = [
        ".config/Bitwarden CLI"
        ".config/rbw"
        ".local/share/rbw"
      ];
    };

    gui = {
      homeManager =
        { pkgs, ... }:
        {
          home.packages = [
            pkgs.bitwarden-desktop
          ];
        };

      persistHome.directories = [
        ".config/Bitwarden"
      ];
    };
  };
}
