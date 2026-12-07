variable "cluster_name" {
  description = "Name of the EKS Auto Mode cluster."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9_-]{0,99}$", var.cluster_name))
    error_message = "cluster_name must be 1-100 letters, numbers, hyphens, or underscores and start with a letter or number."
  }
}

variable "kubernetes_version" {
  description = "Kubernetes version for the cluster. Nitro Sandboxes require EKS 1.36 or later."
  type        = string
  default     = "1.37"

  validation {
    condition     = can(regex("^1\\.(3[6-9]|[4-9][0-9])$", var.kubernetes_version))
    error_message = "kubernetes_version must be 1.36 or later to support Nitro Sandboxes."
  }
}

variable "subnet_ids" {
  description = "At least two private subnets in distinct Availability Zones for EKS control-plane and Auto Mode compute."
  type        = list(string)

  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "Provide at least two subnets in distinct Availability Zones."
  }
}

variable "endpoint_public_access_cidrs" {
  description = "CIDR ranges allowed to reach the public Kubernetes API endpoint."
  type        = list(string)

  validation {
    condition     = length(var.endpoint_public_access_cidrs) > 0 && alltrue([for cidr in var.endpoint_public_access_cidrs : can(cidrhost(cidr, 0))])
    error_message = "Provide one or more valid CIDR ranges for the public Kubernetes API endpoint."
  }
}

variable "tags" {
  description = "Tags applied to the EKS cluster and its IAM role."
  type        = map(string)
  default     = {}
}
