# Kubernetes encryption: at rest and in transit

## At rest

Kubernetes Secret values are base64-encoded in manifests and are not encrypted by that encoding.
Configure encryption at rest for Secrets in the API server/managed control plane, and protect
the key-encryption key with the cloud or enterprise KMS. Provider-managed clusters expose this
as a control-plane setting; self-managed clusters require an API server encryption configuration.
This is cluster configuration, not a Pod manifest. Follow the provider's supported procedure.

Also encrypt persistent volumes and backups at the storage layer. Restrict access to KMS keys,
separate key administration from cluster administration where practical, log key use, and test
rotation/recovery. Existing stored objects may need to be rewritten after enabling encryption;
verify provider behavior and do not assume changing a setting automatically re-encrypts all
existing data.

## In transit

- Use TLS from clients to ingress/gateway and from workloads to external services.
- Use TLS for service-to-service traffic where the threat model requires it; a service mesh can
  manage mutual TLS, but adds operational complexity.
- Protect API server and etcd communication using provider-supported configuration. For
  self-managed etcd, configure mutual TLS and protect CA/private keys.
- Use NetworkPolicy to restrict who can connect. NetworkPolicy is access filtering; it does not
  encrypt traffic.
- Validate certificate identity, trust chain, expiry, renewal, and failure behavior. Do not
  disable certificate verification to work around TLS errors.

## Kubernetes TLS ingress example

This assumes a controller is installed and a certificate has been provisioned. The exact
Ingress API and TLS configuration depend on the chosen controller and certificate workflow.

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: sample-api
  namespace: <application-namespace>
spec:
  tls:
    - hosts: [api.example.invalid]
      secretName: <tls-certificate-secret>
  rules:
    - host: api.example.invalid
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: sample-api
                port:
                  number: 8443
```

This terminates TLS at the ingress controller. Configure backend TLS separately if the
controller-to-service hop must also be encrypted. Avoid putting real certificate/private-key
values in source control; use an approved certificate manager or secret delivery process.

## Validation checklist

1. Confirm the provider/control-plane encryption setting and key association from authoritative
   configuration evidence.
2. Verify storage and backup encryption separately from Kubernetes Secret encryption.
3. Test HTTPS certificate validity and expiry; confirm invalid certificates fail closed.
4. Verify network policy blocks an unauthorized path and permits only intended paths.
5. Confirm keys and certificate material are not present in Git, image layers, or CI logs.
