{...}:
{
  services.postgresql.ensureDatabases = [
    "authentik"
  ];

  services.postgresql.ensureUsers = [
    {
      name = "authentik";
      ensureDBOwnership = true;
    }
  ];
}
