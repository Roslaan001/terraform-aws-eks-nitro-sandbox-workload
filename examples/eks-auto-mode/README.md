# New EKS Auto Mode cluster and Nitro Sandbox workload

This example creates a VPC with private subnets and a NAT gateway, an EKS Auto Mode cluster, the EKS Pod Identity agent add-on, a namespace, and one isolated Nitro Sandbox workload.

Set `cluster_endpoint_public_access_cidrs` to your public IPv4 address with `/32` before applying. The NAT gateway and EKS control plane/compute incur charges. Destroy the example after validation.

```shell
terraform init
terraform plan -var='cluster_endpoint_public_access_cidrs=["203.0.113.10/32"]'
terraform apply -var='cluster_endpoint_public_access_cidrs=["203.0.113.10/32"]'
terraform destroy -var='cluster_endpoint_public_access_cidrs=["203.0.113.10/32"]'
```

Replace the example IP with your own. For an existing cluster, use [`examples/isolated`](../isolated) and follow its inputs.
