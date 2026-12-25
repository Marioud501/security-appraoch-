# GitOps promotion example

1. CI validates and tests source, then builds an image once and pushes it by digest.
2. CI signs that digest. A protected PR updates the GitOps environment manifest to the digest.
3. A reviewer checks the image digest, scan/SBOM evidence, and environment diff.
4. Argo CD reads the approved Git revision and applies it using its own restricted cluster
   identity. CI does not need cluster-admin credentials or direct `kubectl apply` access.
5. Admission policy verifies image signature/identity and pod policy before Kubernetes stores
   the workload. Argo CD reports sync and health state.
6. If unhealthy, revert the GitOps commit or submit a reviewed revert. Ensure automated sync
   behavior is understood; do not rely on an Argo CD UI rollback while auto-sync is enabled.

Restrict the Argo CD project to approved repositories, namespaces, resource kinds, and cluster
destinations. Protect the GitOps repository and production branch. Use a separate promotion
approval for production.
