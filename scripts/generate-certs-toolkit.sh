#!/usr/bin/env bash
set -euo pipefail

# Configuration
FQDN="Daniel-Obare.localdomain"
NAMESPACE="big-data"
REPLICAS=3
OUTDIR="scripts/certs"
TOOLKIT_VERSION="2.5.0"
TOOLKIT_ARCHIVE="nifi-toolkit-${TOOLKIT_VERSION}-bin.zip"
DOWNLOAD_BASE="https://downloads.apache.org/nifi/${TOOLKIT_VERSION}"
DOWNLOAD_URL="${DOWNLOAD_BASE}/${TOOLKIT_ARCHIVE}"

mkdir -p "$OUTDIR"

# Download NiFi Toolkit if needed
if [ ! -f "$TOOLKIT_ARCHIVE" ]; then
  echo "Downloading NiFi Toolkit v${TOOLKIT_VERSION}..."
  curl -fSL "$DOWNLOAD_URL" -o "$TOOLKIT_ARCHIVE"
  echo "Downloaded as $TOOLKIT_ARCHIVE"
fi

unzip -oq "$TOOLKIT_ARCHIVE"

cd "nifi-toolkit-${TOOLKIT_VERSION}/bin"

# Compose SANs
SANS="${FQDN}"
for i in $(seq 0 $((REPLICAS-1))); do
  SANS="${SANS},nifi-${i}.nifi-headless.${NAMESPACE}.svc.cluster.local"
done

echo "Generating TLS materials for SANs: $SANS"
./tls-toolkit.sh standalone \
  --subjectAlternativeNames "$SANS" \
  -o "../../certs" \
  --days 825

# Pick the first node’s keystore/truststore for simplicity
FIRST="$(ls -d ../../certs/nifi-* | head -n1)"
cp "$FIRST/keystore.p12" ../../certs/keystore.p12
cp "$FIRST/truststore.p12" ../../certs/truststore.p12

echo "Keystore and truststore copied to scripts/certs."

echo "Run this to create the Kubernetes TLS secret:"
echo "  kubectl -n ${NAMESPACE} create secret generic nifi-tls \\"
echo "    --from-file=keystore.p12=scripts/certs/keystore.p12 \\"
echo "    --from-file=truststore.p12=scripts/certs/truststore.p12 \\"
echo "    --from-literal=KEYSTORE_PASSWORD='admin' \\"
echo "    --from-literal=TRUSTSTORE_PASSWORD='S0m3-Str0ng-P@ssw0rd'"
