output "cluster_name" {
  value = module.eks.cluster_name
}

output "kubeconfig_command" {
  value = "aws eks update-kubeconfig --name ${module.eks.cluster_name} --region ${var.region}"
}

output "ecr_repository_urls" {
  value = module.ecr.repository_urls
}

output "rds_endpoints" {
  value = module.rds.endpoints
}

output "rds_db_names" {
  value = module.rds.db_names
}

output "rds_username" {
  value = module.rds.username
}

output "rds_passwords" {
  value     = module.rds.passwords
  sensitive = true
}

output "redis_endpoint" {
  value = module.elasticache.endpoint
}

output "sqs_queue_url" {
  value = module.sqs.queue_url
}

output "dynamodb_table_name" {
  value = module.dynamodb.table_name
}
