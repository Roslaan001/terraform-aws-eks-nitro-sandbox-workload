# Terraform AWS EKS Nitro Sandboxes

Creates an Amazon EKS Auto Mode cluster ready to run AWS Nitro Sandbox workloads. The module owns the EKS cluster and its control plane and Auto Mode IAM roles. It accepts VPC subnet IDs so teams can use their existing network.

Nitro Sandboxes require Kubernetes 1.36 or later. Auto Mode supplies the sandbox runtime; set a workload pod's `runtimeClassName` to `isolated-sandbox` or `confidential-sandbox`. This module creates the cluster platform. Deploy individual applications with the [`modules/workload`](modules/workload) module.

## Usage

```hcl
module "nitro_eks" {
  source = "github.com/Roslaan001/terraform-aws-eks-nitro-sandbox-cluster"

  cluster_name                 = "nitro-sandbox-eks"
  kubernetes_version           = "1.37"
  subnet_ids                   = module.network.private_subnet_ids
  endpoint_public_access_cidrs = ["203.0.113.10/32"]
}
```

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
  source = "github.com/Roslaan001/terraform-aws-eks-nitro-sandbox-cluster//modules/workload"

  cluster_name  = module.nitro_eks.cluster_name
  namespace     = "nitro-sandboxes"
  sandbox_modes = ["isolated", "confidential"]
  name          = "data-processor"
  mode          = "isolated"
  image         = "public.ecr.aws/nginx/nginx-unprivileged:alpine"
}
```

See [`modules/workload/README.md`](modules/workload/README.md) for the workload inputs, outputs, security options, and examples. [`examples/eks-auto-mode`](examples/eks-auto-mode) composes the cluster and workload modules in one Terraform root. [`examples/isolated`](examples/isolated) deploys a workload to an existing cluster.

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| `cluster_name` | Name of the EKS Auto Mode cluster | `string` | n/a | yes |
| `subnet_ids` | At least two private subnets in distinct Availability Zones | `list(string)` | n/a | yes |
| `endpoint_public_access_cidrs` | CIDRs allowed to reach the public Kubernetes API endpoint | `list(string)` | n/a | yes |
| `kubernetes_version` | EKS Kubernetes version; Nitro Sandboxes require 1.36+ | `string` | `"1.37"` | no |
| `tags` | Tags applied to supported AWS resources | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| `cluster_name` | EKS cluster name |
| `cluster_arn` | EKS cluster ARN |
| `cluster_endpoint` | Kubernetes API endpoint |
| `cluster_role_arn` | EKS control plane and Auto Mode role ARN |
| `node_role_arn` | Auto Mode node role ARN |
| `cluster_version` | Kubernetes version running on the cluster |

## License

Apache 2.0. See [LICENSE](LICENSE).
