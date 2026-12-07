# Isolated EKS workload example

This example assumes an existing EKS Auto Mode cluster with Nitro Sandbox support and an existing namespace. Set `cluster_name` in a `terraform.tfvars` file, configure AWS credentials, then run Terraform from this directory.

The example creates an isolated workload identity, Pod Identity association, NetworkPolicy, Deployment, and Service. Review the plan before applying and destroy the resources when finished.
