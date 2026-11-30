# AWS Web Infrastructure Using Terraform

A hands-on Terraform project that deploys an Nginx web server on a private EC2 instance, exposed through an internet-facing Application Load Balancer.

Built as the final project of my **7-Day Terraform Learning Series**.

> **Project scope:** This is a learning deployment, not a production-ready architecture. It uses one EC2 instance, one NAT Gateway, and HTTP. GitHub Actions integration is planned but has not been completed or verified.

---

## Architecture

```text
                         Internet
                             |
                          HTTP :80
                             |
                Application Load Balancer
                 Across two public subnets
                             |
                          HTTP :80
                             |
                  Private EC2 instance
                     Running Nginx
                             |
                   Outbound connections
                             |
                        NAT Gateway
                    In a public subnet
                             |
                     Internet Gateway
                             |
                          Internet
```

### Regions

| Component | Region |
|---|---|
| Application infrastructure | Mumbai — `ap-south-1` |
| S3 bucket storing Terraform state | N. Virginia — `us-east-1` |

The backend region and application provider region are configured independently. They do not need to match.

---

## Resources Deployed

### Network

- One VPC
- Two public subnets across two Availability Zones
- Two private subnets across two Availability Zones
- Internet Gateway
- One public NAT Gateway
- Elastic IP for the NAT Gateway
- Public and private route tables
- Routes and subnet associations

### Security

- ALB security group
- Application security group
- Standalone ingress and egress rule resources
- No inbound SSH access

### Compute

- One private EC2 instance
- Amazon Linux 2023 x86_64 AMI
- Nginx installation through user data
- IAM role and instance profile
- `AmazonSSMManagedInstanceCore` policy attachment
- Encrypted root EBS volume
- IMDSv2 required

### Load Balancing

- Internet-facing Application Load Balancer
- HTTP listener on port 80
- Target group with HTTP health checks
- EC2 target attachment

### Terraform State Storage

A separate bootstrap configuration creates:

- S3 state bucket
- Bucket versioning
- SSE-S3 encryption
- Public-access blocking
- HTTPS-only bucket policy

The dev configuration uses this bucket with S3-native state locking.

---

## Repository Structure

```text
.
├── bootstrap/
│   ├── main.tf
│   └── .terraform.lock.hcl
│
├── modules/
│   ├── network/
│   ├── security/
│   ├── compute/
│   │   ├── main.tf
│   │   └── user-data.sh
│   └── alb/
│
├── enviornment/
│   └── dev/
│       ├── backend.tf
│       ├── versions.tf
│       ├── providers.tf
│       ├── variables.tf
│       ├── terraform.tfvars
│       ├── main.tf
│       ├── outputs.tf
│       └── .terraform.lock.hcl
│
├── .gitignore
└── README.md
```

> The directory name `enviornment` matches this repository's current spelling. Use that spelling in commands unless you rename the directory and update references.

Module files may be split into `main.tf`, `variables.tf`, and `outputs.tf`, or combined in a single file. Terraform reads the `.tf` files within each module directory together.

---

## Module Design

| Module | Responsibility | Key outputs |
|---|---|---|
| `network` | VPC, subnets, gateways, and routing | VPC ID and subnet IDs |
| `security` | ALB and application security groups | Security group IDs |
| `compute` | Private EC2 instance and instance identity | Instance ID and private IP |
| `alb` | Load balancer, listener, target group, and attachment | ALB DNS name |

### How the Modules Connect

```text
Network outputs
    |
    +--> VPC ID ------------------> Security module
    |
    +--> Private subnet ID -------> Compute module
    |
    +--> VPC + public subnet IDs -> ALB module

Security outputs
    |
    +--> App security group ------> Compute module
    |
    +--> ALB security group ------> ALB module

Compute output
    |
    +--> Instance ID -------------> ALB target attachment
```

The dev root module coordinates these connections.

All application modules share the dev root configuration's state. Child modules do not automatically receive separate state files.

---

## Network Configuration

### CIDR Allocation

| Resource | CIDR |
|---|---|
| VPC | `10.100.0.0/16` |
| Public subnet A | `10.100.1.0/24` |
| Public subnet B | `10.100.2.0/24` |
| Private subnet A | `10.100.11.0/24` |
| Private subnet B | `10.100.12.0/24` |

The deployment uses `ap-south-1a` and `ap-south-1b`. Confirm these Availability Zones are available to your account before deployment.

### Routing

| Subnets | Default route |
|---|---|
| Public | `0.0.0.0/0` → Internet Gateway |
| Private | `0.0.0.0/0` → NAT Gateway |

The NAT Gateway allows private instances to initiate outbound internet connections. It does not provide unsolicited inbound internet access to those instances.

A subnet's route to an Internet Gateway makes it public; automatic public IP assignment is a separate setting.

---

## Security Group Rules

### ALB Security Group

| Direction | Protocol / Port | Source or Destination |
|---|---|---|
| Inbound | TCP / 80 | `0.0.0.0/0` |
| Outbound | TCP / 80 | Application security group |

### Application Security Group

| Direction | Protocol / Port | Source or Destination |
|---|---|---|
| Inbound | TCP / 80 | ALB security group |
| Outbound | All traffic | `0.0.0.0/0` |

The application instance has no public IP and no inbound SSH rule.

Unrestricted application egress is a lab simplification. Production egress should be reviewed and restricted according to application requirements.

---

## Prerequisites

- Terraform compatible with the repository's `required_version`
- AWS CLI
- Git
- An AWS lab account with appropriate permissions
- Valid AWS authentication
- An Amazon Linux 2023 x86_64 AMI ID from `ap-south-1`

Check your tools and identity:

```bash
terraform version
aws --version
git --version
aws sts get-caller-identity
```

Do not put AWS access keys in Terraform files or commit them to Git.

Temporary credentials, IAM roles, or AWS SSO are preferable to long-lived credentials where supported.

---

## Deploying the Project

> Review all configuration before applying. This project creates chargeable AWS resources.

### 1. Clone the Repository

```bash
git clone https://github.com/vshlsharma/Aws_WebProject_Using_Terraform.git
cd Aws_WebProject_Using_Terraform
```

### 2. Review Account-Specific Settings

Before deployment, update:

- S3 bucket name in the bootstrap configuration
- S3 bucket name and region in `enviornment/dev/backend.tf`
- AWS account restriction in `providers.tf`, if configured
- Application provider region
- Subnet Availability Zones
- AMI ID passed to the compute module
- Environment-specific input values

S3 bucket names must be globally unique. Do not reuse another account's bucket name.

The application provider should explicitly use:

```hcl
region = "ap-south-1"
```

The backend region must match the actual state bucket's region.

### 3. Bootstrap the State Bucket

For a new deployment:

```bash
cd bootstrap

terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
```

Review the plan before approving.

The bootstrap configuration uses its own local state. Preserve that state securely and keep it out of Git.

> If the bucket already exists and is managed by another Terraform state, do not attempt to create or manage it again without a deliberate ownership/import process.

### 4. Configure the Dev Backend

The dev backend uses this structure:

```hcl
terraform {
  backend "s3" {
    bucket       = "YOUR-EXISTING-STATE-BUCKET"
    key          = "aws-web-project/dev/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

Do not copy bootstrap state into the dev configuration. They manage different resources.

### 5. Deploy the Application Infrastructure

From the repository root:

```bash
cd enviornment/dev

terraform init
terraform fmt
terraform validate
terraform plan
```

Review the proposed changes, then:

```bash
terraform apply
```

After deployment:

```bash
terraform output
terraform state list
terraform plan
```

If the configuration and infrastructure agree, the final plan should report:

```text
No changes. Your infrastructure matches the configuration.
```

---

## Accessing the Website

From `enviornment/dev`:

```bash
terraform output -raw website_url
```

Open the returned URL using **HTTP**.

The EC2 startup script and ALB health checks may take several minutes to complete.

### If the Website Does Not Respond

Check:

1. EC2 instance status checks
2. Target group health and failure reason
3. Nginx service status
4. User-data/cloud-init logs
5. ALB and application security group rules
6. Private subnet routing through the NAT Gateway
7. Public subnet routing through the Internet Gateway

If Session Manager access is available:

```bash
sudo cloud-init status --wait
sudo systemctl status nginx --no-pager
curl http://localhost
sudo tail -n 100 /var/log/cloud-init-output.log
```

Session Manager requires a running SSM Agent, suitable instance permissions, outbound connectivity to the required AWS endpoints, and permissions for the user starting the session.

---

## Troubleshooting Lessons

### Region and Availability Zone Mismatch

During deployment, the AWS provider used Mumbai while subnet inputs referenced N. Virginia Availability Zones.

The apply partially succeeded before subnet creation failed.

The recovery process was:

1. Inspect the error.
2. Check existing resources in Terraform state.
3. Explicitly configure the application provider region.
4. Correct subnet Availability Zones.
5. Review a fresh plan.
6. Apply only the remaining changes.

Terraform did not automatically roll back the successfully created resources.

### NAT Route Argument

Private default routes use:

```hcl
nat_gateway_id = aws_nat_gateway.main.id
```

Public default routes use:

```hcl
gateway_id = aws_internet_gateway.main.id
```

Correcting a Terraform argument does not necessarily require an AWS change if the actual route already points to the intended target. Always inspect the plan.

---

## State and Repository Hygiene

Commit:

- Terraform configuration
- Module code
- Non-secret environment inputs
- User-data scripts
- `.terraform.lock.hcl`
- Documentation

Do not commit:

- State files or state backups
- `.terraform/`
- Saved plans
- AWS credentials
- Secret-containing variable files
- Sensitive diagnostic logs

Marking a value `sensitive` redacts normal displays; it does not automatically prevent that value from being stored in state or plans.

---

## GitHub Actions Status

**Infrastructure deployment through GitHub Actions is not yet completed or verified.**

OIDC identity-provider and IAM-role setup was started. The workflow implementation and successful end-to-end pipeline run are deferred until GitHub Actions fundamentals are covered.

Planned workflow:

```text
Pull request
    |
Formatting and validation
    |
Review and merge
    |
OIDC authentication to AWS
    |
Terraform plan
    |
Controlled apply
    |
Website verification
```

No claim is made that CI/CD is operational in the current project.

---

## Cost and Cleanup

This project can incur charges for:

- EC2
- EBS storage
- Application Load Balancer
- NAT Gateway
- Public IPv4 addresses
- Data transfer
- S3 storage and requests

Stopping EC2 alone does not stop all project costs.

### Destroy Application Infrastructure

Ensure no other Terraform operation or deployment workflow is running.

From the repository root:

```bash
cd enviornment/dev

terraform plan -destroy
terraform destroy
```

Review carefully before approving.

This deletes the application infrastructure, including the instance's root disk. Preserve any required data first.

Verify afterward:

```bash
terraform state list
terraform plan -destroy
```

### State Bucket Cleanup

The state bucket is managed separately by `bootstrap/` and is not removed by destroying the dev configuration.

Do not delete the bucket before application cleanup is complete.

The bootstrap bucket has deletion safeguards, and versioning can retain older objects. Fully removing it requires a separate, deliberate cleanup process.

Resources from other labs are not affected by this project's destroy operation.

---

## Limitations

- One EC2 instance: no application-level high availability
- One NAT Gateway: shared egress dependency across Availability Zones
- HTTP only: no TLS certificate or HTTPS listener
- No Auto Scaling
- No database
- No completed CI/CD deployment
- No full monitoring or alerting implementation
- Broad application outbound access for lab simplicity
- Bootstrap state remains local and requires secure backup

Using two ALB subnets does not make a single-instance application highly available.

---

## Future Improvements

- Complete GitHub Actions integration using OIDC
- Add HTTPS with ACM and a domain
- Add Auto Scaling across Availability Zones
- Introduce stronger environment/account isolation
- Add monitoring and alerting
- Add automated security and Terraform tests
- Refine IAM permissions and application egress
- Implement a reviewed AMI update process

---

## What I Learned

- Building reusable Terraform modules
- Connecting modules through inputs and outputs
- Using `for_each` with stable resource identities
- Managing remote state and locking
- Understanding public and private routing
- Restricting application access through security group references
- Bootstrapping an EC2 application with user data
- Recovering from a partially successful apply
- Reviewing plans before changing infrastructure
- Separating a working learning deployment from production readiness

## Author

**Vishal Sharma**

Built as part of a hands-on Terraform and DevOps learning journey.
