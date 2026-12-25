# Cloud & Worker Node Hardening (Steps 1.1–1.3, 1.6)

Quick, copy-ready checks for Cloud IAM, API endpoint, KMS encryption, and worker node hardening.
Replace placeholders with your cluster values and store outputs in your access-controlled evidence store.

## 1.1 SSO, MFA & remove static keys
- Require SSO + MFA for every human user in your cloud console (AWS IAM Identity Center / Azure Entra ID / GCP Cloud Identity).
- Delete unused access keys and shared admin accounts.
- Verify no pod or CI job uses long-lived static cloud keys.

## 1.2 Restrict Kubernetes API endpoint
- Set the managed cluster API endpoint to **private** (or allowlist only VPN / CI IPs).
- **AWS EKS check:**
  ```bash
  aws eks describe-cluster --name <cluster> \
    --query 'cluster.resourcesVpcConfig.{public:endpointPublicAccess,private:endpointPrivateAccess,cidrs:publicAccessCidrs}'
  ```
- Expected: `public: false` (or tightly restricted `cidrs`), `private: true`.

## 1.3 KMS encryption at rest & cloud audit logs
- Enable KMS encryption for Kubernetes Secrets, block volumes, and backups.
- Turn on control-plane audit logs and cloud audit logs (CloudTrail / Activity Log / Cloud Audit Logs).
- **AWS EKS check:**
  ```bash
  aws eks describe-cluster --name <cluster> \
    --query '{encryption:cluster.encryptionConfig,logging:cluster.logging.clusterLogging}'
  ```
- See also: [encryption.md](../examples/kubernetes/encryption.md).

## 1.6 Worker node / host hardening
- Use minimal, supported, regularly patched node images (e.g. Bottlerocket, Container-Optimized OS, hardened Linux).
- Disable public SSH and remove unneeded ports/services.
- Require **IMDSv2** and block pods from reading cloud instance metadata (`http-put-response-hop-limit: 1` on AWS):
  ```bash
  aws ec2 describe-instances --filters "Name=instance-state-name,Values=running" \
    --query 'Reservations[].Instances[].{id:InstanceId,tokens:MetadataOptions.HttpTokens,hops:MetadataOptions.HttpPutResponseHopLimit}'
  ```
- Expected: `tokens: required`, `hops: 1`.
