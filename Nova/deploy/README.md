# NOVA on EKS

Three equivalent ways to deploy NOVA, plus Argo CD definitions. All of them create the same things:
backend + frontend Deployments/Services, a Gateway API `Gateway` + `HTTPRoute`, a `SecretProviderClass`
(AWS Secrets Manager), ServiceAccount (IRSA), ConfigMap, HPAs, PDBs and NetworkPolicies.

The **namespace and ServiceAccount are not created here**. They are provisioned by AWS CDK
(cognitech-AWS-CDK-repo/deployments) or Terraform. The manifests only reference them by name
(
ova namespace, ackend.serviceAccountName / rontend.serviceAccountName) as placeholders.

```text
deploy/
├── manual/
│   ├── kubectl/      # plain YAML       -> kubectl apply -f
│   ├── kustomize/    # base + dev/prod  -> kubectl apply -k
│   └── helm/nova/    # Helm chart       -> helm upgrade --install
└── argocd/           # AppProject + Applications (helm / kustomize / kubectl)
```

## Cluster prerequisites

1. **Gateway API CRDs** and a controller. The manifests use `gatewayClassName: aws-alb`
   (AWS Load Balancer Controller with Gateway API enabled); change it to your GatewayClass.
2. **Secrets Store CSI Driver** and the **AWS provider (ASCP)**, with `syncSecret.enabled=true`.
3. **IAM role for the backend** (IRSA or Pod Identity) allowing `secretsmanager:GetSecretValue` on the secret.
   Attach the role to the ServiceAccount in CDK/Terraform (`eks.amazonaws.com/role-arn`).
4. **Secrets Manager secret** `md-preproduction-use1-dev-awx-saml-sp` holding JSON, e.g. `{"API_KEY": "..."}`.
5. Nodes can pull from the ECR repository used by the CI workflow
   (`nova-backend-<tag>` / `nova-frontend-<tag>`).

Placeholders to edit: namespace, ServiceAccount names, host `nova.example.com`, IRSA role ARN, secret name/region, image tags.

The frontend nginx proxies `/api` to `http://backend:8000`, so the backend Service must stay named `backend`.
The HTTPRoute also routes `/api` straight to the backend.

## kubectl

```powershell
kubectl apply -f deploy/manual/kubectl
```

## Kustomize

```powershell
kubectl apply -k deploy/manual/kustomize/overlays/dev    # namespace nova-dev
kubectl apply -k deploy/manual/kustomize/overlays/prod   # namespace nova, pinned image tags
```

## Helm

```powershell
helm upgrade --install nova deploy/manual/helm/nova -n nova `
  --set gateway.hostname=nova.example.com --set config.allowedOrigins=https://nova.example.com
```

The chart follows the layout of `LittleDoctorUpdate/little-doctor-academy/helm`: one template per resource,
`global.namespace`/`global.appLabel`, `app`/`component` labels, `image.registry/repository` + per-component tag,
configurable probes, security contexts, topology spread, HPA, PDB, NetworkPolicy and optional SecurityGroupPolicy.
`kubectl/` and `kustomize/base` are rendered from this chart (`helm template`), so keep them in sync.

Use an existing shared Gateway instead of creating one: `--set gateway.create=false --set gateway.name=<name> --set gateway.parentNamespace=<ns>`.

## Argo CD

```powershell
kubectl apply -f deploy/argocd/project.yaml
kubectl apply -f deploy/argocd/application-helm.yaml        # pick ONE of these three
# kubectl apply -f deploy/argocd/application-kustomize.yaml # ApplicationSet: dev (auto) + prod (manual)
# kubectl apply -f deploy/argocd/application-kubectl.yaml
```

## GitHub Actions

Two workflows deploy to EKS using OIDC (no stored keys). Each has its own self-contained copy of the manifests in `github-actions/` (same layout as LittleDoctor: `Chart.yaml`, `values.yaml`, `templates/`):

- `.github/workflows/deploy-nova-with-helm.yml` deploys the chart in `github-actions/helm/` (edit `values.yaml` and `templates/` there) (actions: deploy, cleanup, rollback, uninstall).
- `.github/workflows/deploy-nova-with-kustomize.yml` applies `github-actions/kustomize/overlay` on top of `github-actions/kustomize/base` (actions: deploy, diff, rollback, delete).

Both run on pushes to `main` that touch their paths, or manually with optional `backend_tag` / `frontend_tag`. Set `EKS_CLUSTER_NAME` in each workflow before first use. Images are built by `deploy-nova-to-ecr.yml`.

## CloudFront

Point a CloudFront origin at the Gateway's load balancer DNS name, send `/api/*` with caching disabled and all
HTTP methods allowed, and set `NOVA_ALLOWED_ORIGINS` to the CloudFront URL.
