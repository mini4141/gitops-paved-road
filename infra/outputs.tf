output "cluster_name" { value = aws_eks_cluster.this.name }
output "vpc_id" { value = aws_vpc.this.id }
output "ecr_repository" { value = aws_ecr_repository.app.repository_url }
output "artifacts_bucket" { value = aws_s3_bucket.artifacts.bucket }
output "secret_name" { value = aws_secretsmanager_secret.demo.name }
output "irsa_role_arn" { value = aws_iam_role.app.arn }
output "vm_instance_id" { value = aws_instance.vm.id }
