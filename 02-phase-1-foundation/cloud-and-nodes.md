# Cloud & Worker Node Hardening — Execution Runbook (Steps 1.1–1.6)

Copy-ready **Do → Verify → Rollback** steps so you do **not** need to search for commands.
Examples use **AWS EKS** (with Azure AKS / GCP GKE equivalents noted). Replace `<placeholders>`
before running, test in **staging first**, and save outputs in your access-controlled evidence store.

**Prerequisites:** AWS CLI v2 signed in to the right account/region (`aws sts get-caller-identity`)
and `kubectl` pointing at the staging cluster (`kubectl config current-context`).

---

## 1.1 SSO, MFA & remove static access keys

**Goal:** every human uses a named SSO login with MFA; no old or unused long-lived access keys exist.

### Do
1. **Check all IAM users, MFA status, and access keys:**
   ```bash
   aws iam generate-credential-report
   aws iam get-credential-report --query Content --output text | base64 -d > evidence-credential-report.csv
   ```
   Open `evidence-credential-report.csv` (store in your private evidence folder — do **not** commit).
2. **Disable, then delete any unused or old access keys:**
   ```bash
   # Step A: disable first (safe test — reversible if something breaks)
   aws iam update-access-key --user-name <user> --access-key-id <AKIA...> --status Inactive

   # Step B: after confirming nothing broke, delete permanently
   aws iam delete-access-key --user-name <user> --access-key-id <AKIA...>
   ```
3. **Require SSO + MFA:** in AWS IAM Identity Center (Console → *IAM Identity Center* →
   *Settings* → *Authentication*), set MFA to **Every time they sign in**.
   *(Azure: Entra ID Conditional Access · GCP: Cloud Identity 2-Step Verification.)*

### Verify
```bash
# Confirm root has MFA enabled (expect: 1) and no root access keys (expect: 0)
aws iam get-account-summary \
  --query 'SummaryMap.{AccountMFAEnabled:AccountMFAEnabled,AccountAccessKeysPresent:AccountAccessKeysPresent}'

# List active keys for a specific user (expect: empty list for human SSO users)
aws iam list-access-keys --user-name <user> --query 'AccessKeyMetadata[?Status==`Active`]'
```

### Rollback
```bash
aws iam update-access-key --user-name <user> --access-key-id <AKIA...> --status Active
```
*(Only works if you set it to `Inactive` — deleted keys cannot be restored.)*

**Official docs:**
[AWS IAM best practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html) ·
[AWS IAM Identity Center MFA](https://docs.aws.amazon.com/singlesignon/latest/userguide/multi-factor-auth.html)

---

## 1.2 Restrict Kubernetes API endpoint

**Goal:** keep the Kubernetes API server reachable only from your VPC / approved VPN / CI IPs — never `0.0.0.0/0`.

### Do
```bash
# Option A (recommended): fully private API endpoint
aws eks update-cluster-config \
  --region <region> \
  --name <cluster> \
  --resources-vpc-config endpointPublicAccess=false,endpointPrivateAccess=true

# Option B (if CI/admins need public access): allowlist exact IPs only
aws eks update-cluster-config \
  --region <region> \
  --name <cluster> \
  --resources-vpc-config endpointPublicAccess=true,endpointPrivateAccess=true,publicAccessCidrs="<office-or-vpn-ip>/32"
```
> Keep your VPN / bastion / runner path ready **before** setting `endpointPublicAccess=false`,
> otherwise you can lock yourself out of `kubectl`.

### Verify
```bash
aws eks describe-cluster --region <region> --name <cluster> \
  --query 'cluster.resourcesVpcConfig.{public:endpointPublicAccess,private:endpointPrivateAccess,cidrs:publicAccessCidrs}'
```
Expected: `public: false` and `private: true` (or `public: true` with only your `/32` CIDRs — never `0.0.0.0/0`).

### Rollback
```bash
aws eks update-cluster-config \
  --region <region> \
  --name <cluster> \
  --resources-vpc-config endpointPublicAccess=true,endpointPrivateAccess=true,publicAccessCidrs="<admin-ip>/32"
```

**Official docs:**
[Amazon EKS cluster endpoint access control](https://docs.aws.amazon.com/eks/latest/userguide/cluster-endpoint.html)

---

## 1.3 KMS encryption at rest & control-plane audit logs

**Goal:** encrypt Kubernetes Secrets with KMS and turn on all EKS control-plane logs (`api`, `audit`, `authenticator`, `controllerManager`, `scheduler`).

### Do
1. **Create a KMS key (skip if you already have one for the cluster):**
   ```bash
   aws kms create-key --description "EKS secrets encryption - <cluster>" \
     --query 'KeyMetadata.Arn' --output text
   # Turn on automatic annual key rotation
   aws kms enable-key-rotation --key-id <key-id-or-arn>
   ```
2. **Enable KMS envelope encryption for Secrets on EKS:**
   ```bash
   aws eks associate-encryption-config \
     --region <region> \
     --cluster-name <cluster> \
     --encryption-config '[{"resources":["secrets"],"provider":{"keyArn":"<kms-key-arn>"}}]'
   ```
3. **Enable EKS control-plane logging (including `audit`):**
   ```bash
   aws eks update-cluster-config \
     --region <region> \
     --name <cluster> \
     --logging '{"clusterLogging":[{"types":["api","audit","authenticator","controllerManager","scheduler"],"enabled":true}]}'
   ```
4. **Ensure CloudTrail is logging API activity** (console or CLI):
   ```bash
   aws cloudtrail describe-trails --query 'trailList[].{name:Name,multiRegion:IsMultiRegionTrail,bucket:S3BucketName}'
   aws cloudtrail get-trail-status --name <trail-name> --query '{IsLogging:IsLogging}'
   ```

### Verify
```bash
aws eks describe-cluster --region <region> --name <cluster> \
  --query '{encryption:cluster.encryptionConfig,logging:cluster.logging.clusterLogging}'
aws kms get-key-rotation-status --key-id <key-id-or-arn>
```
Expected: `encryption` lists `secrets` with your KMS key ARN; `logging` shows `enabled: true`; `KeyRotationEnabled: true`.

### Rollback
Control-plane logging can be turned off via the same `update-cluster-config` command with `"enabled":false`. KMS Secrets encryption on EKS is **one-way** (cannot be disabled after enabling — plan key policy and backups carefully).

**Official docs:**
[EKS envelope encryption of Kubernetes secrets](https://docs.aws.amazon.com/eks/latest/userguide/enable-kms.html) ·
[EKS control plane logging](https://docs.aws.amazon.com/eks/latest/userguide/control-plane-logs.html) ·
[AWS KMS key rotation](https://docs.aws.amazon.com/kms/latest/developerguide/rotate-keys.html)

---

## 1.4 Workload identity (give each pod its own cloud role)

**Goal:** pods never use static AWS keys or the broad node IAM role — each app gets its own narrow role using **EKS Pod Identity** (preferred on modern EKS) or **IRSA**.

### Do (EKS Pod Identity — simplest option)
1. **Confirm the EKS Pod Identity Agent add-on is installed:**
   ```bash
   aws eks list-addons --cluster-name <cluster>
   # Install if missing:
   aws eks create-addon --cluster-name <cluster> --addon-name eks-pod-identity-agent
   ```
2. **Create a trust policy file (`pod-identity-trust.json`):**
   ```json
   {
     "Version": "2012-10-17",
     "Statement": [{
       "Effect": "Allow",
       "Principal": { "Service": "pods.eks.amazonaws.com" },
       "Action": ["sts:AssumeRole", "sts:TagSession"]
     }]
   }
   ```
3. **Create the IAM role and attach a narrow policy (one secret / one bucket only):**
   ```bash
   aws iam create-role --role-name <app>-pod-role --assume-role-policy-document file://pod-identity-trust.json
   aws iam put-role-policy --role-name <app>-pod-role --policy-name read-own-secret \
     --policy-document '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["secretsmanager:GetSecretValue"],"Resource":"arn:aws:secretsmanager:<region>:<account>:secret:<app>-*"}]}'
   ```
4. **Associate the role with the app's ServiceAccount** (from [app-serviceaccount.yaml](manifests/app-serviceaccount.yaml)):
   ```bash
   aws eks create-pod-identity-association \
     --cluster-name <cluster> \
     --namespace <namespace> \
     --service-account <service-account-name> \
     --role-arn arn:aws:iam::<account>:role/<app>-pod-role
   ```
   *(Azure: AKS Workload Identity · GCP: GKE Workload Identity Federation for GKE.)*

### Verify
```bash
aws eks list-pod-identity-associations --cluster-name <cluster> --namespace <namespace>
# Inside a test pod using that ServiceAccount:
aws sts get-caller-identity   # expect: arn:aws:sts::<account>:assumed-role/<app>-pod-role/...
```

### Rollback
```bash
aws eks delete-pod-identity-association --cluster-name <cluster> --association-id <id>
```

**Official docs:**
[EKS Pod Identity](https://docs.aws.amazon.com/eks/latest/userguide/pod-identities.html) ·
[EKS IAM roles for service accounts (IRSA)](https://docs.aws.amazon.com/eks/latest/userguide/iam-roles-for-service-accounts.html)

---

## 1.5 Lock down security groups / firewall egress

**Goal:** node/cluster security groups allow **only** the ports in [allowed-flows.md](../01-architecture/allowed-flows.md) — no open `0.0.0.0/0` SSH/DB/app ports.

### Do
1. **List rules that are open to the whole internet (`0.0.0.0/0` or `::/0`):**
   ```bash
   aws ec2 describe-security-groups --filters "Name=vpc-id,Values=<vpc-id>" \
     --query 'SecurityGroups[].{id:GroupId,name:GroupName,openIngress:IpPermissions[?IpRanges[?CidrIp==`0.0.0.0/0`]].{from:FromPort,to:ToPort,proto:IpProtocol}}'
   ```
2. **Remove an unwanted open ingress rule (example: SSH port 22):**
   ```bash
   aws ec2 revoke-security-group-ingress \
     --group-id <sg-id> --protocol tcp --port 22 --cidr 0.0.0.0/0
   ```
3. **Allow only required outbound egress** (example: HTTPS 443 to the remote integration server IP):
   ```bash
   aws ec2 authorize-security-group-egress \
     --group-id <node-sg-id> --protocol tcp --port 443 --cidr <remote-server-ip>/32
   ```
   *(Manage final rules in Terraform / OpenTofu so drift doesn't happen.)*

### Verify
```bash
aws ec2 describe-security-groups --group-ids <sg-id> \
  --query 'SecurityGroups[].{ingress:IpPermissions,egress:IpPermissionsEgress}'
```
Expected: no unexpected `0.0.0.0/0` ingress rules; egress matches [allowed-flows.md](../01-architecture/allowed-flows.md).

### Rollback
Re-add the exact removed rule with `aws ec2 authorize-security-group-ingress` (record it in your change ticket first).

**Official docs:**
[EKS security group requirements and considerations](https://docs.aws.amazon.com/eks/latest/userguide/sec-group-reqs.html) ·
[Amazon VPC security groups](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html)

---

## 1.6 Worker node / host hardening (IMDSv2, hop limit, patching)

**Goal:** require **IMDSv2** with hop limit `1` so pods cannot steal the worker node's IAM credentials, disable public SSH, and keep node AMIs patched.

### Do
1. **Enforce IMDSv2 and `http-put-response-hop-limit: 1` on existing running nodes:**
   ```bash
   for id in $(aws ec2 describe-instances \
     --filters "Name=tag:eks:cluster-name,Values=<cluster>" "Name=instance-state-name,Values=running" \
     --query 'Reservations[].Instances[].InstanceId' --output text); do
     aws ec2 modify-instance-metadata-options \
       --instance-id "$id" \
       --http-tokens required \
       --http-put-response-hop-limit 1 \
       --http-endpoint enabled
   done
   ```
   > **Important:** set the same `MetadataOptions` in your **Launch Template / Karpenter EC2NodeClass** so new nodes automatically get `httpTokens: required` and `httpPutResponseHopLimit: 1`.
   > (Note: if a workload uses the old **node role** instead of Pod Identity/IRSA, migrate it in step `1.4` *before* setting hop limit `1`.)
2. **Use a minimal, patched node image** (e.g. Bottlerocket or latest EKS-optimized AMI) and keep SSH disabled (use AWS Systems Manager Session Manager instead when emergency node access is needed).

### Verify
```bash
aws ec2 describe-instances \
  --filters "Name=tag:eks:cluster-name,Values=<cluster>" "Name=instance-state-name,Values=running" \
  --query 'Reservations[].Instances[].{id:InstanceId,tokens:MetadataOptions.HttpTokens,hops:MetadataOptions.HttpPutResponseHopLimit,publicIp:PublicIpAddress}'
```
Expected: `tokens: required`, `hops: 1`, `publicIp: null`.

### Rollback
```bash
aws ec2 modify-instance-metadata-options \
  --instance-id <instance-id> --http-put-response-hop-limit 2 --http-tokens required
```

**Official docs:**
[AWS EC2 — Configure IMDSv2](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-instance-metadata-service.html) ·
[EKS best practices — IAM & IMDSv2](https://docs.aws.amazon.com/eks/latest/best-practices/identity-and-access-management.html)
