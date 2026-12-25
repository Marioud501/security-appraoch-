# Secure CI Workflow

[secure-ci.yml](secure-ci.yml) runs three jobs in order. Each job has one clear responsibility and only the permissions it needs.

```mermaid
flowchart LR
  J1["1 · checks<br/>every PR & main"] --> J2["2 · build-and-scan<br/>only if Dockerfile exists"]
  J2 --> J3["3 · publish-and-sign<br/>protected main only"]
```

| Job | When it runs | Overall purpose | Permissions |
|---|---|---|---|
| **1. `checks`** | Every pull request and push to `main` | Fast safety check on the code and YAML (secrets, code defects, vulnerable dependencies, valid Kubernetes schemas) — fails early before building anything. | Read-only (`contents: read`) |
| **2. `build-and-scan`** | Only when a root `Dockerfile` exists and `checks` passed | Builds the container image **once**, scans the real image for vulnerabilities, and produces its component list (SBOM). | Read-only (`contents: read`) |
| **3. `publish-and-sign`** | Only on pushes to protected `main` when a `Dockerfile` exists | Publishes that **exact** tested image to private ECR, signs it, and verifies the signature so the cluster can trust it. | Read-only + short-lived OIDC (`id-token: write`) |

## Key design choices
- **Built once, shipped once:** the image scanned in Job 2 is the exact image pushed and signed in Job 3.
- **No static cloud keys:** Job 3 uses short-lived GitHub OIDC credentials to assume the AWS role.
- **PRs cannot publish:** pull requests never get publishing or signing permissions.
- **Saves runner time:** stale runs on the same branch/PR are cancelled automatically, and `build-and-scan` is skipped on repos without a `Dockerfile`.

## Optional: send SBOM to Dependency-Track (CycloneDX)
Job 2 includes an optional step that uploads `sbom.cdx.json` to **OWASP Dependency-Track**, waits
for processing, and **fails the build** if `CRITICAL` or `HIGH` findings exceed your limit. It is
skipped automatically unless you configure:
- Repository variable: `DTRACK_URL` (e.g. `https://dtrack.example.com`)
- Repository secret: `DTRACK_API_KEY` (with `BOM_UPLOAD`, `VIEW_PORTFOLIO`, `VIEW_VULNERABILITY`)
- Optional variables: `DTRACK_MAX_CRITICAL` (default `0`) and `DTRACK_MAX_HIGH` (default `0`)

For the full GitOps deployment flow, see [CI/CD and GitOps](../../docs/05-ci-cd-gitops.md).
