module "eks" {

  source  = "terraform-aws-modules/eks/aws"
  version = "~> 21.0"

  # Cluster information
  name               = local.name
  kubernetes_version = "1.33"

  endpoint_public_access                   = true
  enable_cluster_creator_admin_permissions = true

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  addons = {
    vpc-cni = {
      most_recent    = true
      before_compute = true
    }

    kube-proxy = {
      most_recent = true
    }

    coredns = {
      most_recent = true
    }
  }

  # Control plane network
  control_plane_subnet_ids = module.vpc.intra_subnets

  # Managed node groups
  eks_managed_node_groups = {

    viable-eks-ng = {

      instance_types = ["c7i-flex.large"]

      min_size     = 2
      max_size     = 3
      desired_size = 2

      capacity_type = "SPOT"
    }
  }

  tags = {
    Environment = local.env
    Terraform   = "true"
  }
}