#!/bin/sh
# Regenerates values-secret.yaml + .admin-credentials (mode 600, both gitignored).
# Never prints secret values. Use: make secrets
set -e
cd "$(dirname "$0")/.."
umask 077
python3 - <<'EOF'
import secrets
vals = {k: secrets.token_hex(20) for k in (
    "apiserverKey","apiserverSecret","fileserverKey","fileserverSecret",
    "readinessprobeKey","readinessprobeSecret","secureAuthTokenSecret",
    "testUserKey","testUserSecret")}
pw = secrets.token_urlsafe(24)
out = ["clearml:"]
out += [f'  {k}: "{v}"' for k, v in vals.items()]
out.append("apiserver:\n  additionalConfigs:\n    apiserver.conf: |\n      auth {\n        fixed_users {\n          enabled: true\n          pass_hashed: false\n          users: [\n            { username: \"admin\", password: \"%s\", name: \"CervantesLabs Admin\" }\n          ]\n        }\n      }" % pw)
open("values-secret.yaml","w").write("\n".join(out) + "\n")
open(".admin-credentials","w").write("username=admin\npassword=%s\n" % pw)
EOF
chmod 600 values-secret.yaml .admin-credentials
echo "wrote values-secret.yaml .admin-credentials (600). Admin creds: .admin-credentials"
