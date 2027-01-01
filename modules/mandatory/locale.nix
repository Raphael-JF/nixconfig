{ pkgs, ... }:

{
  time.timeZone = "Europe/Paris";

  i18n = 
    {
      defaultLocale = "en_US.UTF-8";
    };

  console.keyMap = "fr";

  environment.systemPackages = with pkgs; [
    kitty.terminfo
  ];
}
