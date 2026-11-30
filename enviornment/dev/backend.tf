terraform {
  backend "s3" {
    bucket       = "tf-web-state-408852559482-us-east-1"
    key          = "aws-web-project/dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}