{ config, lib, ... }:

let
  domain = config.globals.server-url;
  user = "authelia-main";
in
{
  sops.secrets = lib.genAttrs [
    "authelia-oidc-hmac-secret"
    "authelia-oidc-private-key"
  ] (_: {
    owner = user;
    group = user;
    mode = "0400";
    restartUnits = [ "authelia-main.service" ];
  });

  services.authelia.instances.main = {
    secrets = {
      oidcHmacSecretFile =
        config.sops.secrets.authelia-oidc-hmac-secret.path;

      oidcIssuerPrivateKeyFile =
        config.sops.secrets.authelia-oidc-private-key.path;
    };

    # settings.identity_providers.oidc = {
    #   clients = [
    #     {
    #       client_id = "recipiz";
    #       client_name = "Recipiz";
    #       client_secret = "$pbkdf2-sha512$310000$q6Hd.JauXrroNFy.AHl4EQ$4LOBG35qU6OlgxVC3JHbUy7UeT0xj4TfzhASVmgdlpNJ.b8Z6H0FVi5eNlJaNXUkjqRgkOGFiMwEtlYtPt3efA";
    #
    #       public = false;
    #       authorization_policy = "one_factor";
    #
    #       require_pkce = true;
    #       pkce_challenge_method = "S256";
    #
    #       redirect_uris = [
    #         "https://recipiz.${domain}/api/auth/callback"
    #       ];
    #
    #       scopes = [
    #         "openid"
    #         "profile"
    #         "email"
    #         "groups"
    #       ];
    #
    #       grant_types = [ "authorization_code" ];
    #       response_types = [ "code" ];
    #
    #       token_endpoint_auth_method = "client_secret_basic";
    #     }
    #   ];
    # };
  };
}
