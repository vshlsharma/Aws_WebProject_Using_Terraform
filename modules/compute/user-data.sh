#!/bin/bash
set -euxo pipefail

# Retry package installation in case networking is briefly unavailable.
for attempt in 1 2 3 4 5; do
  if dnf install -y nginx; then
    break
  fi
  sleep 15
done

rpm -q nginx

cat > /usr/share/nginx/html/index.html <<'HTML'
<!DOCTYPE html>
<html>
<head>
  <title>Terraform AWS Project</title>
</head>
<body>
  <h1>Terraform deployment successful!</h1>
  <p>Private EC2 + Nginx + modular Terraform.</p>
  <p>Next: Application Load Balancer and GitHub Actions.</p>
</body>
</html>
HTML

systemctl enable --now nginx
systemctl enable --now amazon-ssm-agent