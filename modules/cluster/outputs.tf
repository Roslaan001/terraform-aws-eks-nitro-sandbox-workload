output "cluster_name" {
  description = "Name of the EKS Auto Mode cluster."
  value       = aws_eks_cluster.this.name
}

output "cluster_arn" {
  description = "ARN of the EKS Auto Mode cluster."
  value       = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  description = "Kubernetes API endpoint."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_role_arn" {
  description = "IAM role assumed by the EKS control plane and Auto Mode."
  value       = aws_iam_role.cluster.arn
}

output "node_role_arn" {
  description = "IAM role assigned to EKS Auto Mode compute nodes."
  value       = aws_iam_role.node.arn
}

output "cluster_version" {
  description = "Kubernetes version running on the EKS cluster."
  value       = aws_eks_cluster.this.version
}
