# Architecture

```text
Operator / load generator
          |
    port-forward or Ingress
          |
     ClusterIP Service
          |
   +------+------+------+
   |             |      |
API pod 1    API pod 2  ... API pod 6
   |             |          (HPA)
   +------ /metrics ------> Prometheus (optional)
                              |
                           Grafana
```

The API is intentionally stateless, so Kubernetes can replace, update, and horizontally scale its
pods without data synchronization. CPU requests give the Horizontal Pod Autoscaler a denominator
for utilization. The bounded `/work` endpoint creates repeatable CPU demand without an external
load-testing binary.

## Production mapping

| Local lab | AWS production analogue |
|---|---|
| Docker Desktop Kubernetes | Amazon EKS |
| Local Docker image | Amazon ECR |
| NodePort/port-forward | AWS Load Balancer Controller |
| Kubernetes ConfigMap | ConfigMap or AWS AppConfig |
| Kubernetes Secret (when needed) | AWS Secrets Manager with External Secrets |
| Metrics API | EKS metrics-server / managed observability |
| Prometheus annotations | Amazon Managed Service for Prometheus |
| Grafana | Amazon Managed Grafana or in-cluster Grafana |

