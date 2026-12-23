{ pkgs, config, lib, ... }:
{

  config = { 
    services.zerotierone.enable = true; # for modding and multiplayer
    environment.systemPackages = [
      pkgs.heroic
      pkgs.discord
      pkgs.prismlauncher
      (pkgs.writeShellScriptBin "autoclicker" ''
        echo "-> Hold [Numpad 8] to spam left click   "
        echo "-> Hold [Numpad 9] to spam right click  "
        echo "Starting autoclicker..."
        exec ${pkgs.theclicker}/bin/theclicker run -d"/dev/input/event0" -c25 -C0 -l72 -r73 -H 
      '')
      pkgs.bottles
    ];
    programs.steam.enable = true;


    services.sunshine = {
      enable = true;
      autoStart = true;
      capSysAdmin = true; # only needed for Wayland -- omit this when using with Xorg
      openFirewall = true;
    };
  };
}
