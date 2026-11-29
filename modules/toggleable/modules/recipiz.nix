{ inputs, config, ... }:
{
  imports = [
    inputs.recipiz.nixosModules.default
    ./postgresql.nix
  ];
  config = {
    services.recipiz = {
      enable = true;

      packageDirectory = "/var/lib/recipiz";
      backendPort = config.globals.ports.recipiz-backend;
      frontendUrl = "recipiz.${config.globals.server-url}";
    };

    sops.secrets.recipiz-oidc-client-secret = {
      owner = "recipiz";
      mode = "0400";
      restartUnits = [ "recipiz-backend.service" ];
    };

    systemd.services.recipiz-backend.environment = {
      OIDC_ISSUER =
        "https://auth.${config.globals.server-url}";

      OIDC_REDIRECT_URI =
        "https://${config.services.recipiz.frontendUrl}/api/auth/callback";

      OIDC_CLIENT_SECRET_FILE =
        config.sops.secrets.recipiz-oidc-client-secret.path;
    };

  };
}
