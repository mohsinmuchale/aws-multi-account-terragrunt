inputs = {
  role_name = "my-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "ec2.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })

  policy_arns = [
    "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
  ]

  tags = {
    ManagedBy = "terraform"
  }
}


Same module:

iam-role
   │
   ├── EKS IRSA
   ├── EC2-role
   ├── Lambda
   ├── ECS
   ├── Cross-account 
   └── Any custom trust relationship (service account as well used for DCB)