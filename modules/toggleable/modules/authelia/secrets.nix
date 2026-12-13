{lib, config, ...}:
let 
  user = "authelia-main";
  secrets = config.sops.secrets;
in
{
  sops.secrets = lib.genAttrs [
    "jwtSecretFile"
    "oidcIssuerPrivateKeyFile"
    "oidcHmacSecretFile"
    "sessionSecretFile"
    "storageEncryptionKeyFile"

    "authelia-ldap-password"
  ] (_: {
    owner = user;
    group = user;
    sopsFile = ./secrets.yaml;
    mode = "0400";
    restartUnits = [ "authelia-main.service" ];
  });

  services.authelia.instances.main.secrets = {
    jwtSecretFile = secrets.jwtSecretFile.path;
    oidcIssuerPrivateKeyFile = secrets.oidcIssuerPrivateKeyFile.path;
    oidcHmacSecretFile = secrets.oidcHmacSecretFile.path;
    sessionSecretFile = secrets.sessionSecretFile.path;
    storageEncryptionKeyFile = secrets.storageEncryptionKeyFile.path;
  };
}
