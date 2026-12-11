{lib, config,...}:
{
  services.jackett = {
    enable = true;
    port = config.globals.ports.jackett;
    dataDir = "/var/lib/jackett/.config/Jackett";
  };
}
