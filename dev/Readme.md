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


Here’s a cleaned-up and structured version you can use in your `README.md` for setting up **Prometheus + Grafana monitoring** for your Apache NiFi deployment on Kubernetes:

---

# 📈 Monitor Apache NiFi with Prometheus and Grafana on Kubernetes

This guide adds **Prometheus** and **Grafana** to monitor your Apache NiFi instance running in Kubernetes.

---

## 🚀 1. Deploy Prometheus

### 1.1 Create Monitoring Namespace

```bash
kubectl create namespace monitoring
```

---

### 1.2 Prometheus Config: `prometheus-config.yaml`

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: prometheus-config
  namespace: monitoring
data:
  prometheus.yml: |
    global:
      scrape_interval: 15s
    scrape_configs:
      - job_name: 'nifi'
        static_configs:
          - targets: ['nifi-service.big-data.svc.cluster.local:9092']
```

---

### 1.3 Prometheus Deployment: `prometheus-deployment.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: prometheus
  namespace: monitoring
spec:
  replicas: 1
  selector:
    matchLabels:
      app: prometheus
  template:
    metadata:
      labels:
        app: prometheus
    spec:
      containers:
        - name: prometheus
          image: prom/prometheus:latest
          args:
            - "--config.file=/etc/prometheus/prometheus.yml"
          ports:
            - containerPort: 9090
          volumeMounts:
            - name: config-volume
              mountPath: /etc/prometheus
      volumes:
        - name: config-volume
          configMap:
            name: prometheus-config
```

---

### 1.4 Prometheus Service: `prometheus-service.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: prometheus-service
  namespace: monitoring
spec:
  type: NodePort
  selector:
    app: prometheus
  ports:
    - port: 9090
      targetPort: 9090
      nodePort: 30090
```

---

## 📊 2. Deploy Grafana

### 2.1 Grafana Deployment: `grafana-deployment.yaml`

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: grafana
  namespace: monitoring
spec:
  replicas: 1
  selector:
    matchLabels:
      app: grafana
  template:
    metadata:
      labels:
        app: grafana
    spec:
      containers:
        - name: grafana
          image: grafana/grafana:latest
          ports:
            - containerPort: 3000
```

---

### 2.2 Grafana Service: `grafana-service.yaml`

```yaml
apiVersion: v1
kind: Service
metadata:
  name: grafana-service
  namespace: monitoring
spec:
  type: NodePort
  selector:
    app: grafana
  ports:
    - port: 3000
      targetPort: 3000
      nodePort: 30030
```

---

## 🔌 3. Modify NiFi Setup to Expose Metrics

### 3.1 Update `nifi-statefulset.yaml`

Add the following under `container.ports`:

```yaml
- containerPort: 9092
  name: metrics
```

---

### 3.2 Update `nifi-service.yaml`

Modify the ports section:

```yaml
ports:
  - port: 9443
    targetPort: 9443
    name: https
  - port: 9092
    targetPort: 9092
    name: metrics
```

Then re-apply the changes:

```bash
kubectl apply -f nifi-statefulset.yaml
kubectl apply -f nifi-service.yaml
```

---

### 3.3 Enable PrometheusReportingTask in NiFi UI

1. Open: [https://localhost:9443](https://localhost:9443)
2. Go to **Global Menu** → **Controller Settings**
3. Navigate to the **Reporting Tasks** tab
4. Click ➕ to add a new Reporting Task:

   * Select: `PrometheusReportingTask`
   * Set:

     * **Metrics Endpoint Port:** `9092`
     * **Metrics Endpoint Path:** `/metrics`
   * Click **Enable**, then **Start**

> ✅ This exposes metrics at:
> `http://<nifi-pod>:9092/metrics`

---

## ✅ 4. Apply All Monitoring Resources

```bash
kubectl apply -f prometheus-config.yaml
kubectl apply -f prometheus-deployment.yaml
kubectl apply -f prometheus-service.yaml
kubectl apply -f grafana-deployment.yaml
kubectl apply -f grafana-service.yaml
```

---

## 🌐 Access Dashboards

| Tool       | URL                                              | Port  |
| ---------- | ------------------------------------------------ | ----- |
| Prometheus | [http://localhost:30090](http://localhost:30090) | 30090 |
| Grafana    | [http://localhost:30030](http://localhost:30030) | 30030 |

> 🧠 Default Grafana credentials:
> **Username:** `admin`
> **Password:** `admin`

---

## 📌 Tips

* In Grafana, add **Prometheus** as a data source using `http://prometheus-service:9090`
* Import a NiFi dashboard or create your own using the `/metrics` endpoint data.

---

Let me know if you'd like to include a **ready-made Grafana dashboard JSON**, **ingress configuration**, or **persistent storage** for Grafana/Prometheus.
