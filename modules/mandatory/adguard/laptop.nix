{ globals, lib, ...}:
{
  networking.networkmanager.ensureProfiles.profiles.wg-home.ipv4.dns =
    lib.mkForce "${globals.server.wg-home-ip};";
}
