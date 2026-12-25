# WAF based on ModSecurity(international site)

## Target site and region
- Site: international; Region: ap-southeast-1

## Verified regional facts
- Public image: CentOS 7.6 64bit (available in ap-southeast-1)
- Flavor: s6.medium.2 available; bandwidth 5 Mbit/s default

## Resources and network
- Reuse the user's existing subnet and security group: both resource IDs are user inputs at deploy time (no VPC/subnet/security group is created; do not guess IDs)
- 1 ECS (system disk 100 GB SAS) + 1 EIP
- WAF upstream IP list and TLS certificate/key are user inputs (certificate key is sensitive)

## Application deployment entry
- Install script managed by the release platform; formal version uses the platform placeholder, test version uses {{userdata_url}}
- Script parameters: EIP address, upstream IP list, TLS certificate and key

## Outputs
- Description output with the WAF public IP and usage notes

## Deliverables
- Formal: build-a-WAF-based-on-modsecurity.tf
- Test: build-a-WAF-based-on-modsecurity-test.tf
