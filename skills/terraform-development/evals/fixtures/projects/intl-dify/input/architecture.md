# Dify LLM application development platform (international site)

## Target site and region
- Site: international; Region: ap-southeast-1

## Verified regional facts
- Public image: Ubuntu 22.04 server 64bit
- Flavor: x1.8u.16g (Flexus X) available; bandwidth 300 Mbit/s default

## Resources and network
- New VPC (192.168.0.0/16) and subnet
- New security group, inbound: 80/tcp and 443/tcp for the web entry (public), 22/tcp for login
- 1 ECS (system disk 100 GB SAS) + 1 EIP
- Charging: postPaid by default

## Application deployment entry
- Install script managed by the release platform; formal version uses the platform placeholder, test version uses {{userdata_url}}

## Outputs
- Description output: after about 10 minutes, visit http://<EIP>/

## Deliverables
- Formal: building-a-dify-llm-application-development-platform.tf
- Test: building-a-dify-llm-application-development-platform-test.tf
