variable "name" { type = string }
variable "eks_version" { type = string }
variable "cluster_subnet_ids" { type = list(string) }
variable "node_subnet_ids" { type = list(string) }
variable "node_instance_types" { type = list(string) }
variable "desired_size" { type = number }
variable "min_size" { type = number }
variable "max_size" { type = number }

# AWS Academy: NÃO criamos IAM. Usamos a LabRole que já existe.
data "aws_iam_role" "lab" {
  name = "LabRole"
}

resource "aws_eks_cluster" "this" {
  name     = "${var.name}-eks"
  version  = var.eks_version
  role_arn = data.aws_iam_role.lab.arn

  vpc_config {
    subnet_ids              = var.cluster_subnet_ids
    endpoint_public_access  = true
    endpoint_private_access = true
  }

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }
}

# hop limit 2 permite que os pods usem as credenciais da LabRole (via metadata)
# para acessar SQS e DynamoDB sem guardar chaves em Secret.
resource "aws_launch_template" "nodes" {
  name_prefix = "${var.name}-nodes-"

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }
}

resource "aws_eks_node_group" "this" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${var.name}-nodes"
  node_role_arn   = data.aws_iam_role.lab.arn
  subnet_ids      = var.node_subnet_ids
  instance_types  = var.node_instance_types
  ami_type        = "AL2023_x86_64_STANDARD"

  scaling_config {
    desired_size = var.desired_size
    min_size     = var.min_size
    max_size     = var.max_size
  }

  launch_template {
    id      = aws_launch_template.nodes.id
    version = aws_launch_template.nodes.latest_version
  }
}

output "cluster_name" { value = aws_eks_cluster.this.name }
output "cluster_security_group_id" {
  value = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}
