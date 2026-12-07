# EKS Auto Mode cluster submodule

Creates a new EKS Auto Mode cluster with the AWS-managed compute, networking, load balancing, and block storage capabilities required for Nitro Sandbox workloads.

The caller supplies private subnets in at least two Availability Zones and explicit CIDRs for the public Kubernetes API endpoint. AWS requires Kubernetes 1.36 or later for Nitro Sandboxes. The cluster creator receives cluster-admin access through EKS access bootstrap.

Use this submodule when creating a cluster, then use the root module in this repository to deploy a Nitro Sandbox workload. For a complete network, cluster, namespace, and workload example, see [`examples/eks-auto-mode`](../../examples/eks-auto-mode).
