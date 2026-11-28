{ pkgs, lib, config,   ... }:
{
  config = {
    
    systemd.tmpfiles.rules = lib.concatLists (
      lib.mapAttrsToList
        (name: cfg: [
          "d ${cfg.savePath} 2770 icloudSystemUser-${name} icloudPhotos -"
          "a+ /data/nextcloud/data - - - - u:icloudSystemUser-${name}:--x"
        ])
        config.services.icloud-backup.instances
    );

    globals.raph-services = 
      lib.mapAttrs' (name: cfg: lib.nameValuePair
        ("icloud-backup-${name}")
        {
          healthchecks = true; # Enable healthchecks for this service if healthchecks is working
        }
      )
      config.services.icloud-backup.instances;

    systemd.services =
      lib.mapAttrs' 
      (name: cfg: lib.nameValuePair
        ("icloud-backup-${name}")
          (
            {
              description = "iCloud backup for ${name}";

              serviceConfig = {
                Type = "oneshot";
                User = "icloudSystemUser-${name}";
                UMask = "0007";
              };
              script = ''
                ${pkgs.icloudpd}/bin/icloudpd \
                  --directory ${cfg.savePath} \
                  --folder-structure "{:%Y/%m}" \
                  --username ${cfg.appleID}\
                  --cookie-directory ~/cookies
              '';
              unitConfig = {
                OnSuccess = "nextcloud-update-cache.service";
              };
            }
          )
        )
        config.services.icloud-backup.instances;

    systemd.timers = 
      lib.mapAttrs' (name: cfg: lib.nameValuePair
        ("icloud-backup-${name}")
        (
          {
            description = "Timer for iCloud backup for ${name}";

            timerConfig = {
              OnCalendar = "*-*-* 03:00:00"; # Run every day at 3 AM
              Persistent = true; # Run the job immediately if it was missed (e.g., if the computer was off)
            };

            wantedBy = [ "timers.target" ];
          }
        )
      )
      config.services.icloud-backup.instances;
  };
}
