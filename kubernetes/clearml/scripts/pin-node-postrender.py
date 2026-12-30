#!/usr/bin/env python3
# Post-renderer for ns clearml (helm install --post-renderer):
#  1. force every workload onto $NODE_NAME (chart's asyncdelete Dept has no nodeSelector)
#  2. drop ES privileged initContainer 'configure-sysctl': it writes host-global
#     vm.max_map_count (unauthorized host change). ES runs with node.store.allow_mmap=false.
import os, sys, yaml
NODE_NAME = os.environ.get("NODE_NAME")
if not NODE_NAME:
    sys.exit("NODE_NAME not set (source .env)")
NODE = {"kubernetes.io/hostname": NODE_NAME}
KINDS = {"Deployment", "StatefulSet", "Job", "DaemonSet", "Pod"}
docs = [d for d in yaml.safe_load_all(sys.stdin) if d]
for d in docs:
    if d.get("kind") in KINDS:
        spec = d.get("spec", {})
        tpl = spec.get("template", spec)
        tpl.setdefault("spec", {}).setdefault("nodeSelector", {}).update(NODE)
        spec = tpl["spec"]
        for ic in list(spec.get("initContainers") or []):
            if ic.get("name") == "configure-sysctl":
                spec["initContainers"].remove(ic)
        if not spec.get("initContainers"):
            spec.pop("initContainers", None)
yaml.safe_dump_all(docs, sys.stdout, sort_keys=False)
