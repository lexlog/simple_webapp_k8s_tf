# simplewebapp-flask Helm chart

Deploys the example Flask application with a Deployment, Service, optional
HorizontalPodAutoscaler, ConfigMap, and Secret.

## Install

```bash
helm install simplewebapp ./helm/simplewebapp \
  --namespace staging --create-namespace \
  --values helm/simplewebapp/values.example.yaml \
  --set container.image=<registry>/simplewebapp \
  --set container.image_tag=1.0.0
```

## Important values

| Value | Default | Description |
| --- | --- | --- |
| `app.name` | `simplewebapp-flask` | Base name for generated resources |
| `app.port` | `5000` | Container port |
| `deployment.replicas` | `1` | Initial replica count when the HPA is disabled |
| `hpa.enabled` | `true` | Create a HorizontalPodAutoscaler |
| `hpa.minReplicas` / `hpa.maxReplicas` | `1` / `3` | HPA bounds |
| `podDisruptionBudget.enabled` | `false` | Create a PodDisruptionBudget |
| `podDisruptionBudget.minAvailable` | `1` | Minimum available pods during voluntary disruptions |
| `container.image` | `your-registry/simplewebapp` | Image repository |
| `container.image_tag` | `latest` | Image tag |
| `container.pullPolicy` | `IfNotPresent` | Image pull policy |
| `service.type` | `LoadBalancer` | Service type |
| `configMap.data` | example values | Non-secret environment variables |
| `secrets.create` | `true` | Render a Secret from `secrets.data` |
| `secrets.existingSecret` | `""` | Use an existing Secret instead |
| `secrets.data` | base64 placeholders | Base64-encoded secret values |

Resources are named from `app.name` and installed into `.Release.Namespace`, so
the chart works in any namespace.

## Secrets

The default placeholders decode to `replace-me`. Do not use them outside a
demo. Prefer an external secret manager:

```yaml
secrets:
  create: false
  existingSecret: simplewebapp-secret
```

The referenced Secret must contain `SECRET_KEY` and `DB_PASSWORD` keys.
