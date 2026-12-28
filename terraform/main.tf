module "networking" {
  source   = "./modules/networking"
  name     = var.project
  vpc_cidr = var.vpc_cidr
}

module "eks" {
  source              = "./modules/eks"
  name                = var.project
  eks_version         = var.eks_version
  cluster_subnet_ids  = concat(module.networking.public_subnet_ids, module.networking.private_subnet_ids)
  node_subnet_ids     = module.networking.public_subnet_ids
  node_instance_types = var.node_instance_types
  desired_size        = var.node_desired_size
  min_size            = var.node_min_size
  max_size            = var.node_max_size
}

module "rds" {
  source            = "./modules/rds"
  name              = var.project
  vpc_id            = module.networking.vpc_id
  subnet_ids        = module.networking.private_subnet_ids
  allowed_sg_id     = module.eks.cluster_security_group_id
  db_instance_class = var.db_instance_class
}

module "elasticache" {
  source        = "./modules/elasticache"
  name          = var.project
  vpc_id        = module.networking.vpc_id
  subnet_ids    = module.networking.private_subnet_ids
  allowed_sg_id = module.eks.cluster_security_group_id
  node_type     = var.redis_node_type
}

module "dynamodb" {
  source     = "./modules/dynamodb"
  table_name = "ToggleMasterAnalytics"
}

module "sqs" {
  source     = "./modules/sqs"
  queue_name = "${var.project}-events"
}

module "ecr" {
  source       = "./modules/ecr"
  repositories = var.ecr_repositories
}
