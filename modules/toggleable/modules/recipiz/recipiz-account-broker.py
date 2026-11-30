"""Internal-only LLDAP broker. Never return credentials or upstream error details."""
import json
import os
import re
import socketserver
import subprocess
import tempfile
import time
import urllib.request
from http.server import BaseHTTPRequestHandler
from pathlib import Path

SOCKET = "/run/recipiz-account-broker/broker.sock"
CREDENTIALS = Path(os.environ["CREDENTIALS_DIRECTORY"])
HTTP = os.environ["LLDAP_HTTP"]
BASE = os.environ["LLDAP_BASE"]
GLOBAL_CREATED = []
LAST_ATTEMPT = {}


def post(path, body, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["Authorization"] = "Bearer " + token
    request = urllib.request.Request(HTTP + path, json.dumps(body).encode(), headers)
    with urllib.request.urlopen(request, timeout=4) as response:
        return json.loads(response.read(1048576))


def token(admin=False):
    name, file = ("admin", "lldap-admin") if admin else ("authelia", "lldap-readonly")
    return post("/auth/simple/login", {
        "username": name, "password": (CREDENTIALS / file).read_text().strip()
    })["token"]


def graphql(t, query, variables=None):
    response = post("/api/graphql", {"query": query, "variables": variables or {}}, t)
    if response.get("errors") or not response.get("data"):
        raise RuntimeError("Directory operation failed")
    return response["data"]


def identity(body):
    username = body.get("username")
    if not isinstance(username, str) or not username or len(username) > 128:
        return 400, {"error": "Identifiant invalide"}
    user = graphql(token(), "query($id:String!){user(userId:$id){uuid groups{displayName}}}", {"id": username})["user"]
    groups = {g["displayName"] for g in user["groups"]}
    if not groups.intersection({"recipiz", "admins"}):
        return 403, {"error": "Accès interdit"}
    return 200, {"uuid": user["uuid"]}


def register(body):
    username, password = body.get("username"), body.get("password")
    if not isinstance(username, str) or not re.fullmatch(r"[a-z0-9][a-z0-9_.-]{2,29}", username):
        return 400, {"error": "Nom invalide (3–30 caractères minuscules)"}
    if not isinstance(password, str) or not 12 <= len(password) <= 128 or "\0" in password or "\n" in password or "\r" in password:
        return 400, {"error": "Mot de passe invalide (12–128 caractères)"}
    # LLDAP expects a mail attribute. Use a reserved, non-deliverable domain.
    email = username + "@recipiz.invalid"
    now = time.monotonic()
    GLOBAL_CREATED[:] = [x for x in GLOBAL_CREATED if x + 3600 > now]
    for key, value in list(LAST_ATTEMPT.items()):
        if value + 60 < now:
            LAST_ATTEMPT.pop(key, None)
    if len(GLOBAL_CREATED) >= 30 or username in LAST_ATTEMPT:
        return 429, {"error": "Veuillez réessayer plus tard"}
    GLOBAL_CREATED.append(now)
    LAST_ATTEMPT[username] = now
    t = token(admin=True)
    groups = graphql(t, "{groups{id displayName}}")["groups"]
    group = next(g["id"] for g in groups if g["displayName"] == "recipiz")
    # Never modify or link an existing account. Creation is a separate operation.
    try:
        created = graphql(t, "mutation($user:CreateUserInput!){createUser(user:$user){uuid}}",
                          {"user": {"id": username, "email": email, "displayName": username}})
    except RuntimeError:
        return 409, {"error": "Compte non disponible"}
    try:
        with tempfile.NamedTemporaryFile(mode="wb") as f:
            f.write(password.encode())
            f.flush()
            subprocess.run([os.environ["LDAPPASSWD"], "-x", "-H", os.environ["LLDAP_LDAP"],
                            "-D", "uid=admin,ou=people," + BASE,
                            "-y", str(CREDENTIALS / "lldap-admin"), "-T", f.name,
                            "uid=" + username + ",ou=people," + BASE],
                           stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True, timeout=10)
        result = graphql(t, "mutation($id:String!,$group:Int!){addUserToGroup(userId:$id,groupId:$group){ok}}",
                         {"id": username, "group": group})
        if not result["addUserToGroup"]["ok"]:
            raise RuntimeError("Group assignment failed")
    except Exception:
        # Roll back only the account just created; never touch a pre-existing user.
        try:
            current = graphql(t, "query($id:String!){user(userId:$id){uuid}}", {"id": username})["user"]
            if current["uuid"] == created["createUser"]["uuid"]:
                graphql(t, "mutation($id:String!){deleteUser(userId:$id){ok}}", {"id": username})
        except Exception:
            print("Registration rollback failed; administrator review required", flush=True)
        raise
    return 201, {"message": "Compte créé"}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        self.connection.settimeout(20)
        try:
            length = int(self.headers.get("Content-Length", "0"))
            # Node's http client may send chunked bodies; clients must send Content-Length.
            if not 0 < length <= 8192:
                self.respond(400, {"error": "Requête invalide"})
                return
            body = json.loads(self.rfile.read(length))
            if not isinstance(body, dict):
                self.respond(400, {"error": "Requête invalide"})
                return
            if self.path == "/identity":
                status, data = identity(body)
            elif self.path == "/register":
                status, data = register(body)
            else:
                status, data = 404, {"error": "Route inconnue"}
            self.respond(status, data)
        except Exception:
            self.respond(503, {"error": "Service de comptes indisponible"})

    def respond(self, status, data):
        content = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(content)))
        self.end_headers()
        self.wfile.write(content)


if __name__ == "__main__":
    Path(SOCKET).unlink(missing_ok=True)
    with socketserver.UnixStreamServer(SOCKET, Handler) as server:
        os.chmod(SOCKET, 0o660)
        server.serve_forever()
