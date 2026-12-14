{...}:
{
  imports = [
    # ./modules/backup-usb
    ./modules/homepage
    ./modules/icloud-backup
    ./modules/nextcloud
    ./modules/duckdns
        ./modules/tv
    # ./modules/authelia
    # ./modules/auth-backend
    ./modules/authentik

    ./modules/sgbd

    ./modules/postgresql.nix
    ./modules/recipiz
    ./modules/no-suspend.nix
    ./modules/healthchecks.nix
    ./modules/lldap.nix
    ./modules/qbittorent
  ];
}
