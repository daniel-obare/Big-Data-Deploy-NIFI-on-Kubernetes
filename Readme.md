Here’s a clean and well-structured version you can use as a `README.md` file for your Git repository:

---

# 🚀 Deploy Apache NiFi on Kubernetes (Docker Desktop)

This guide walks you through deploying **Apache NiFi** on a local Kubernetes cluster using **Docker Desktop**. It includes secure configuration with a `ConfigMap`, persistent storage using `hostPath`, and a basic `StatefulSet` setup.

---

## 📁 Kubernetes YAML Manifests

### 1. Namespace: `big-data.yaml`

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: big-data
```

---

### 2. ConfigMap: `nifi-configmap.yaml`

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: nifi-customer-config
  namespace: big-data
data:
  customer_details.json: |
    {
      "name": "John Doe",
      "title": "engineer",
      "city": "Nairobi"
    }
```

---

### 3. PersistentVolume: `nifi-pv.yaml`

```yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: nifi-pv
  namespace: big-data
spec:
  capacity:
    storage: 1Gi
  accessModes:
    - ReadWriteOnce
  hostPath:
    path: /mnt/data/nifi
```

> 📝 Note: On Windows (Docker Desktop), the path will be mounted as:
> `C:\Users\<your-name>\.docker\mnt\data\nifi`

---

### 4. PersistentVolumeClaim: `nifi-pvc.yaml`

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: nifi-pvc
  namespace: big-data
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
```

---

### 5. Service: `nifi-service.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: nifi-service
  namespace: big-data
spec:
  type: ClusterIP
  ports:
    - port: 9443
      targetPort: 9443
      protocol: TCP
      name: https
    - port: 9092
      targetPort: 9092
      name: metrics
  selector:
    app: nifi

```

---

### 6. StatefulSet: `nifi-statefulset.yaml`

```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: nifi
  namespace: big-data
spec:
  serviceName: nifi-service
  replicas: 1
  selector:
    matchLabels:
      app: nifi
  template:
    metadata:
      labels:
        app: nifi
    spec:
      containers:
        - name: nifi
          image: apache/nifi:latest
          ports:
            - containerPort: 9443
              name: https
            - containerPort: 9092
              name: metrics
          env:
            - name: SINGLE_USER_CREDENTIALS_USERNAME
              valueFrom:
                secretKeyRef:
                  name: nifi-credentials
                  key: SINGLE_USER_CREDENTIALS_USERNAME
            - name: SINGLE_USER_CREDENTIALS_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: nifi-credentials
                  key: SINGLE_USER_CREDENTIALS_PASSWORD
            - name: NIFI_WEB_HTTPS_PORT
              value: "9443"
            - name: NIFI_WEB_HTTPS_HOST
              value: localhost
          volumeMounts:
            - name: nifi-storage
              mountPath: /data
            - name: config-volume
              mountPath: /data/customer_details.json
              subPath: customer_details.json
      volumes:
        - name: config-volume
          configMap:
            name: nifi-customer-config
        - name: nifi-storage
          persistentVolumeClaim:
            claimName: nifi-pvc
```

---

## 🧪 Deployment Steps

Run the following commands in your terminal or PowerShell to deploy NiFi:

```bash
kubectl apply -f big-data.yaml
kubectl apply -f nifi-configmap.yaml
kubectl apply -f nifi-pv.yaml
kubectl apply -f nifi-pvc.yaml
kubectl apply -f nifi-service.yaml
kubectl apply -f nifi-statefulset.yaml
```

---

## 🌐 Access NiFi UI

Forward the NiFi service port to your local machine:

```bash
kubectl port-forward svc/nifi-service 9443:9443 -n big-data
```

Then open your browser and visit:
➡️ [https://localhost:9443](https://localhost:9443)

> 🔐 **Default Credentials**:
> **Username:** `admin`
> **Password:** `123456789012`

---

## 📦 Directory Structure (Optional)

```
.
├── big-data.yaml
├── nifi-configmap.yaml
├── nifi-pv.yaml
├── nifi-pvc.yaml
├── nifi-service.yaml
└── nifi-statefulset.yaml
```

---

## ✅ Notes

* This setup is designed for **local development** using **Docker Desktop** with Kubernetes enabled.
* For production, consider:

  * Using **Secrets** instead of plain text passwords
  * Persistent storage via **PVCs backed by cloud storage**
  * Ingress controller for access
  * Prometheus/Grafana for monitoring


