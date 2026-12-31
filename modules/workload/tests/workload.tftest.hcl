mock_provider "aws" {
  mock_data "aws_region" {
    defaults = {
      name   = "us-east-1"
      region = "us-east-1"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
      arn        = "arn:aws:iam::123456789012:root"
    }
  }

  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::123456789012:role/mock-workload"
    }
  }

  mock_resource "aws_kms_key" {
    defaults = {
      arn    = "arn:aws:kms:us-east-1:123456789012:key/mock-workload"
      key_id = "mock-workload"
    }
  }
}

mock_provider "kubernetes" {}

run "isolated_workload_uses_runtime_and_identity" {
  command = apply

  variables {
    cluster_name  = "nitro-test"
    namespace     = "nitro-sandboxes"
    sandbox_modes = ["isolated"]
    name          = "isolated-app"
    image         = "public.ecr.aws/nginx/nginx-unprivileged:alpine"
    port          = 8080
    allow_ingress = true
    account_id    = "123456789012"
    aws_region    = "us-east-1"
  }

  assert {
    condition     = kubernetes_deployment_v1.this[0].spec[0].template[0].spec[0].runtime_class_name == "isolated-sandbox"
    error_message = "Isolated deployments must use the isolated-sandbox RuntimeClass."
  }

  assert {
    condition     = strcontains(aws_iam_role.this.assume_role_policy, "pods.eks.amazonaws.com")
    error_message = "Workload roles must trust EKS Pod Identity."
  }

  assert {
    condition     = length(aws_kms_key.this) == 0 && length(kubernetes_network_policy_v1.ingress) == 1
    error_message = "Isolated mode should not create an attestation KMS key and should create the requested ingress policy."
  }
}

run "confidential_workload_has_attestation_key" {
  command = apply

  variables {
    cluster_name        = "nitro-test"
    namespace           = "nitro-sandboxes"
    sandbox_modes       = ["confidential"]
    name                = "conf-app"
    mode                = "confidential"
    image               = "public.ecr.aws/nginx/nginx-unprivileged@sha256:a77f1af2603df07bbf73221721393ab5d687de83462106937143e86460514f1e"
    run_as_user         = 101
    run_as_group        = 101
    cedar_policy_base64 = "cG9saWN5"
    expected_pcr17      = ["111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111"]
    account_id          = "123456789012"
    aws_region          = "us-east-1"
  }

  assert {
    condition     = kubernetes_deployment_v1.this[0].spec[0].template[0].spec[0].runtime_class_name == "confidential-sandbox"
    error_message = "Confidential deployments must use the confidential-sandbox RuntimeClass."
  }

  assert {
    condition     = length(aws_kms_key.this) == 1 && strcontains(aws_kms_key.this[0].policy, "kms:RecipientAttestation:PCR17")
    error_message = "Confidential workloads must create a KMS key gated on PCR17 attestation."
  }
}
