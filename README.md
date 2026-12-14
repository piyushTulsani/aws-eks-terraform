# AWS EKS Infrastructure with Terraform

![Terraform](https://img.shields.io/badge/Terraform-7B42BC?logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-EKS-FF9900)
![Kubernetes](https://img.shields.io/badge/Kubernetes-1.33-326CE5?logo=kubernetes&logoColor=white)

An Amazon EKS cluster provisioned with Terraform, with worker nodes in private subnets and a sample nginx application deployed using Kubernetes YAML.

## Architecture

```mermaid
flowchart TB
    dev["Developer laptop<br/>Terraform + kubectl"]

    subgraph aws["AWS Cloud - ap-south-1"]
        cp["EKS control plane<br/>(managed by AWS)"]

        subgraph vpc["VPC (2 Availability Zones)"]
            igw["Internet Gateway"]

            subgraph public["Public subnets"]
                nat["NAT Gateways"]
            end

            subgraph intra["Intra subnets"]
                eni["Control plane network interfaces"]
            end

            subgraph private["Private subnets"]
                n1["Worker node 1<br/>nginx pod"]
                n2["Worker node 2<br/>nginx pod"]
            end
        end
    end

    dev -->|"HTTPS (public endpoint)"| cp
    cp --- eni
    eni <--> n1
    eni <--> n2
    n1 --> nat
    n2 --> nat
    nat --> igw
```

## Tech Stack

| Area | Used |
|---|---|
| Infrastructure as Code | Terraform |
| Terraform modules | `terraform-aws-modules/vpc/aws`, `terraform-aws-modules/eks/aws` (~> 21.0) |
| Orchestration | Amazon EKS (Kubernetes 1.33) |
| Compute | Managed node group, SPOT `c7i-flex.large`, 2 nodes (max 3) |
| Add-ons | `vpc-cni`, `kube-proxy`, `coredns` |
| Sample app | nginx (2 replicas, ClusterIP service) |

## Project Structure

```
.
├── eks.tf            # EKS cluster, add-ons, node group
├── vpc.tf            # VPC, subnets, NAT Gateways
├── provider.tf       # AWS provider
├── terraform.tf      # Terraform settings
├── locals.tf         # Common values
├── nginx.yaml        # Deployment and Service
└── screenshots/
```

## Prerequisites

- AWS account and configured AWS CLI
- Terraform
- kubectl

## Deploy

```bash
terraform init
terraform plan
terraform apply

aws eks update-kubeconfig --region ap-south-1 --name viable-eks-cluster
kubectl apply -f nginx.yaml
kubectl get nodes,deploy,pods,svc -o wide
```

Open the app locally:

```bash
kubectl port-forward service/nginx 8080:80
```

Then visit `http://localhost:8080`.

## Troubleshooting

### Node group failed: `NodeCreationFailure: Unhealthy nodes`

| Step | Detail |
|---|---|
| Symptom | Two EC2 instances launched, but the node group status was `Create failed` |
| Check | `aws eks list-addons` returned an empty list |
| Root cause | `vpc-cni` was not installed before the nodes, so they never became `Ready` |
| Fix | Added `before_compute = true` to the `vpc-cni` add-on |
| Result | Both nodes `Ready` |

### Cluster access for kubectl

Added `enable_cluster_creator_admin_permissions = true` so the IAM user running Terraform gets cluster admin access.

## Cleanup

```bash
terraform destroy
```

## Cost Note

EKS, EC2 and NAT Gateways are billed while running. Kubernetes 1.33 is now in EKS extended support, which costs more. Use a version in standard support for new deployments.

## Screenshots

See the [`screenshots`](./screenshots) folder.
