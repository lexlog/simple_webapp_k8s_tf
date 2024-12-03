variable "cluster_name" {
  description = "Name of the EKS cluster"
  default     = "simple-eks-cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for the EKS cluster"
  default     = "1.36"
  type        = string
}

variable "aws_region" {
  description = "AWS region for resources"
  default     = "eu-west-1"
  type        = string
}

variable "cluster_public_access_cidrs" {
  description = "CIDR blocks allowed to reach the public EKS API endpoint. Restrict this in production."
  default     = ["0.0.0.0/0"]
  type        = list(string)
}
