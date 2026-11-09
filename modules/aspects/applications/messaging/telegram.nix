# Telegram Desktop Messaging App Aspect
{
  den.aspects.applications.messaging.telegram = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = [
          pkgs.telegram-desktop
        ];
      };

    persistHome.directories = [
      ".local/share/TelegramDesktop"
    ];
  };
}
