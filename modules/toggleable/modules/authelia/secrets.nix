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
    jwtSecretFile = secrets.jwtSecretFile;
    oidcIssuerPrivateKeyFile = secrets.oidcIssuerPrivateKeyFile;
    oidcHmacSecretFile = secrets.oidcHmacSecretFile;
    sessionSecretFile = secrets.sessionSecretFile;
    storageEncryptionKeyFile = secrets.storageEncryptionKeyFile;
  };
}
