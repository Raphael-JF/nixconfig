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
          enableHealthcheck = true;
          systemdUnit = "${name}.service";
        };
      })
    (config.services.icloud-backup.instances or {});
}
