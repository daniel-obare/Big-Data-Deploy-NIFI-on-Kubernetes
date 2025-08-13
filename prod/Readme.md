# 1) Namespace & base
kubectl apply -f prod/base/00-namespace.yaml

# 2) Secrets (TLS, auth, zk)
# (Run one-time; see commands above)
# - nifi-tls
# - nifi-auth
# - nifi-zk

# 3) Deploy base
kubectl apply -k prod/base

# 4) Platform-specific exposure
# OpenShift:
kubectl apply -k prod/overlays/openshift
oc adm policy add-scc-to-user anyuid -z nifi -n big-data

# Rancher:
kubectl apply -k prod/overlays/rancher

# Bare-metal:
kubectl apply -k prod/overlays/baremetal

# 5) Verify
kubectl -n big-data get pods -l app=nifi
kubectl -n big-data get svc nifi nifi-headless

When all 3 pods are Ready, open:

OpenShift Route: https://Daniel-Obare.localdomain/

Ingress FQDN: https://Daniel-Obare.localdomain/

LoadBalancer IP: https://<lb-ip>/

Login with your single-user credentials from nifi-auth.


# zookeeper
kubectl -n big-data create secret generic nifi-zk \
  --from-literal=ZK_CONNECT='zk-0.zk-headless.big-data.svc.cluster.local:2181,zk-1.zk-headless.big-data.svc.cluster.local:2181,zk-2.zk-headless.big-data.svc.cluster.local:2181'
