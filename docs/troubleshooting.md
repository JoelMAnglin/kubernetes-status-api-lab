# Troubleshooting Runbook

## HPA shows `<unknown>` CPU

**Cause:** The cluster metrics API is missing or has not collected samples yet.

```powershell
kubectl top nodes
kubectl get --raw "/apis/metrics.k8s.io/v1beta1/nodes"
kubectl describe hpa status-api -n status-api
```

Enable Kubernetes metrics-server using the method supported by your cluster, then wait about one
minute. Do not modify the HPA target to hide an unavailable metrics pipeline.

## `ImagePullBackOff`

The local manifest uses `imagePullPolicy: IfNotPresent`. Build the exact image name before deploy:

```powershell
docker build -t kubernetes-status-api-lab:local .
```

For a remote cluster, push the image to a registry and update the Deployment image reference.

## Port 18080 is already in use

Select another local port:

```powershell
.\scripts\port-forward.ps1 -LocalPort 18081
.\scripts\verify-lab.ps1 -BaseUrl http://127.0.0.1:18081
```

## Pods are not ready

```powershell
kubectl get pods -n status-api
kubectl describe pod -n status-api -l app.kubernetes.io/name=status-api
kubectl logs -n status-api deployment/status-api --tail=100
kubectl get events -n status-api --sort-by=.lastTimestamp
```

Check image availability, probe failures, scheduling constraints, and resource pressure in that
order.

## Load test does not scale beyond two pods

1. Confirm metrics work with `kubectl top pods -n status-api`.
2. Confirm the HPA target with `kubectl describe hpa status-api -n status-api`.
3. Increase `-Workers` or `-Iterations` gradually.
4. Keep a second terminal running `kubectl get hpa,pods -n status-api -w`.

Scaling is not instant: metrics collection, HPA evaluation, image startup, and readiness probes all
contribute to the observed delay.

