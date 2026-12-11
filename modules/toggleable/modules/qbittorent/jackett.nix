{lib, config,...}:
{
  services.jackett = {
    enable = true;
    port = lib.mkOption {
      default = config.globals.ports.jackett;

    dataDir = "/var/lib/jackett/.config/Jackett";
    };
  };
}
