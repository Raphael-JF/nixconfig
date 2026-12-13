{ config, lib, ... }:

let
  domain = config.globals.server-url;
in
{

  # see https://www.authelia.com/configuration/identity-providers/openid-connect/clients/
  services.authelia.instances.main.settings.identity_providers.oidc = {
    clients = [
      {
        client_id = "nextcloud";
        client_name = "Nextcloud";

        # Hash PBKDF2 du secret partagé
        client_secret = "$pbkdf2-sha512$310000$5eDYtTUm9rJEea3sZtvCjA$91JGazE3dOMazNSx4gVJY5OIR3ApAuzywi2r.uxiP0gZTWIZkWYydsdeiGsu/rJkQZQea5dJjvyy2w4EP17QgQ";

        public = false;
        authorization_policy = "one_factor";

        require_pkce = true;
        pkce_challenge_method = "S256";

        redirect_uris = [
          "https://files.${domain}/apps/user_oidc/code"
        ];

        scopes = [
          "openid"
          "profile"
          "email"
          "groups"
        ];

        grant_types = [ "authorization_code" ];
        response_types = [ "code" ];
        
        consent_mode = "implicit";

        token_endpoint_auth_method = "client_secret_post";
        access_token_signed_response_alg = "none";
        userinfo_signed_response_alg = "none";
      }
    ];
  }; 
}
