{ lib, config, ...}:
{
  globals.raph-services = lib.mapAttrs'
    (profile: _:
      let
        name = "icloud-backup-${profile}";
      in
      lib.nameValuePair name {
        aliases = {
          enable = true;
          systemdUnit = "${name}.service";
        };
        healthcheck = {
          enable = true;
          systemdUnit = "${name}.service";
        };
      })
    (config.services.icloudBackup.instances);
}
