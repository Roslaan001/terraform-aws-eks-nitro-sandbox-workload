# Terraform AWS EKS Nitro Sandboxes

Creates an Amazon EKS Auto Mode cluster ready to run AWS Nitro Sandbox workloads. The module owns the EKS cluster and its control plane and Auto Mode IAM roles. It accepts VPC subnet IDs so teams can use their existing network.

Nitro Sandboxes require Kubernetes 1.36 or later. Auto Mode supplies the sandbox runtime; set a workload pod's `runtimeClassName` to `isolated-sandbox` or `confidential-sandbox`. This module creates the cluster platform. Deploy individual applications with the [`modules/workload`](modules/workload) module.

## Usage

```hcl
module "nitro_eks" {
  source  = "Roslaan001/eks-nitro-sandboxes/aws"
  version = "0.2.1"

  cluster_name                 = "nitro-sandbox-eks"
  kubernetes_version           = "1.37"
  subnet_ids                   = module.network.private_subnet_ids
  endpoint_public_access_cidrs = ["203.0.113.10/32"] # Replace with your public IPv4 address and /32
}
```

Replace `203.0.113.10/32` with the public IP range trusted to reach your cluster API. The address is reserved for documentation and will not match your network.

The caller provides at least two private subnets in distinct Availability Zones and restricts the public API endpoint to trusted CIDRs. The module enables EKS Auto Mode compute, networking, and block storage, creates the cluster and node IAM roles with the required AWS managed policies, and installs the Pod Identity agent required by workload modules.

## Deploy a workload separately

Configure the Kubernetes provider in the calling root module from an EKS data source, then pass the cluster name to the workload submodule:

```hcl
data "aws_eks_cluster" "this" {
  name = module.nitro_eks.cluster_name
}

provider "kubernetes" {
  host                   = data.aws_eks_cluster.this.endpoint
  cluster_ca_certificate = base64decode(data.aws_eks_cluster.this.certificate_authority[0].data)
  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"
    args        = ["eks", "get-token", "--cluster-name", module.nitro_eks.cluster_name]
  }
}

module "worker" {
  source  = "Roslaan001/eks-nitro-sandboxes/aws//modules/workload"
  version = "0.2.1"

  cluster_name  = module.nitro_eks.cluster_name
  namespace     = "nitro-sandboxes"
  sandbox_modes = ["isolated", "confidential"]
  name          = "data-processor"
  mode          = "isolated"
  image         = "public.ecr.aws/nginx/nginx-unprivileged:alpine"
}
```

See [`modules/workload/README.md`](modules/workload/README.md) for the workload inputs, outputs, security options, and examples. [`examples/eks-auto-mode`](examples/eks-auto-mode) composes the cluster and workload modules in one Terraform root. [`examples/isolated`](examples/isolated) deploys a workload to an existing cluster.

## Related AWS Nitro Sandboxes Repositories

| Repository | Purpose |
| --- | --- |
| [`terraform-aws-eks-nitro-sandboxes-blueprint`](https://github.com/Roslaan001/terraform-aws-eks-nitro-sandboxes-blueprint) | End-to-end EKS Auto Mode production blueprint with VPC, Cedar policy, and KMS PCR17/PCR8 attestation |
| [`terraform-aws-ecs-nitro-sandboxes`](https://github.com/Roslaan001/terraform-aws-ecs-nitro-sandboxes) | Terraform module for Amazon ECS Managed Instances services running in AWS Nitro Sandboxes |
| [`terraform-aws-ec2-nitro-sandboxes`](https://github.com/Roslaan001/terraform-aws-ec2-nitro-sandboxes) | Terraform module for EC2 Nitro Sandbox parent hosts with Firecracker and a boot-time memory pool |
| [`aws-eks-nitro-sandbox-ami`](https://github.com/Roslaan001/aws-eks-nitro-sandbox-ami) | Versioned EKS Nitro Sandbox AMI builder for managed and self-managed node groups |
| [`aws-ecs-ec2-nitro-sandbox-ami`](https://github.com/Roslaan001/aws-ecs-ec2-nitro-sandbox-ami) | Amazon ECS on self-managed EC2 Nitro Sandbox parent AMI builder |
| [`aws-ec2-nitro-sandbox-ami`](https://github.com/Roslaan001/aws-ec2-nitro-sandbox-ami) | Amazon EC2 Nitro Sandbox parent AMI builder |
