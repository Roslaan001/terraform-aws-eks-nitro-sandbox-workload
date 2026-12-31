mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn  = "arn:aws:iam::123456789012:role/mock"
      name = "mock"
    }
  }
}

run "creates_auto_mode_cluster_with_nitro_supported_version" {
  command = apply

  variables {
    cluster_name                 = "nitro-test"
    kubernetes_version           = "1.37"
    subnet_ids                   = ["subnet-a", "subnet-b"]
    endpoint_public_access_cidrs = ["198.51.100.10/32"]
  }

  assert {
    condition     = aws_eks_cluster.this.compute_config[0].enabled && aws_eks_cluster.this.compute_config[0].node_role_arn == aws_iam_role.node.arn
    error_message = "Auto Mode compute must be enabled with its separate node role."
  }

  assert {
    condition     = toset(aws_eks_cluster.this.compute_config[0].node_pools) == toset(["general-purpose", "system"]) && aws_eks_cluster.this.version == "1.37"
    error_message = "The cluster must enable both standard Auto Mode node pools on a Nitro-supported Kubernetes release."
  }

  assert {
    condition     = aws_eks_cluster.this.kubernetes_network_config[0].elastic_load_balancing[0].enabled && aws_eks_cluster.this.storage_config[0].block_storage[0].enabled
    error_message = "Auto Mode networking and block storage capabilities must be enabled."
  }

  assert {
    condition     = aws_eks_addon.pod_identity_agent.cluster_name == aws_eks_cluster.this.name && aws_eks_addon.pod_identity_agent.addon_name == "eks-pod-identity-agent"
    error_message = "The platform must install the EKS Pod Identity agent needed by workload modules."
  }
}

run "rejects_pre_nitro_sandbox_kubernetes_version" {
  command = plan

  variables {
    cluster_name                 = "nitro-test"
    kubernetes_version           = "1.35"
    subnet_ids                   = ["subnet-a", "subnet-b"]
    endpoint_public_access_cidrs = ["198.51.100.10/32"]
  }

  expect_failures = [var.kubernetes_version]
}
