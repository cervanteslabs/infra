#!/bin/sh
# Fails if tracked files contain live secret values / key material,
# or if secret files are not gitignored.
set -e
cd "$(dirname "$0")/.."
fail=0
for sf in values-secret.yaml .env; do
  [ -f "$sf" ] || continue
  for v in $(python3 - "$sf" <<'PYX'
import re,sys
s=open(sys.argv[1]).read()
vals=[x for x in re.findall(r'"[A-Za-z0-9_-]{20,}"', s)]
vals+=[l.split("=",1)[1] for l in s.splitlines() if l and not l.startswith("#") and "=" in l and len(l.split("=",1)[1])>=10]
print(" ".join(vals))
PYX
); do
    if grep -qFr "$v" values.yaml namespace.yml storage.yml pvc.yml quota.yml networkpolicy.yml backups.yml storageclass.yml Makefile scripts/* 2>/dev/null; then
      echo "SECRET LEAK in tracked files ($sf)"; fail=1
    fi
    if grep -rqF "$v" docs 2>/dev/null; then echo "SECRET LEAK in docs ($sf)"; fail=1; fi
  done
done
if grep -rEl "BEGIN (RSA|OPENSSH|EC) PRIVATE KEY" values.yaml docs Makefile scripts 2>/dev/null; then fail=1; fi
[ -f .admin-credentials ] && { git check-ignore -q .admin-credentials || { echo ".admin-credentials NOT ignored"; fail=1; }; }
[ -f .env ] && { git check-ignore -q .env || { echo ".env NOT ignored"; fail=1; }; }
[ -f values-secret.yaml ] && { git check-ignore -q values-secret.yaml || { echo "values-secret.yaml NOT ignored"; fail=1; }; }
[ $fail -eq 0 ] && echo "secret scan clean"
exit $fail
