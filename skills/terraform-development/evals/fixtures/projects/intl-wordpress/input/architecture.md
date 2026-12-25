# Personal website based on WordPress (international site)

## Target site and region
- Site: international; Region: tr-west-1

## Verified regional facts
- Public image: CentOS 7.6 64bit (available in tr-west-1)
- Flavor: t6.medium.2 available; bandwidth 300 Mbit/s

## Resources and network
- New VPC and subnet
- New security group, inbound: 80/tcp (public web), 22/tcp (login)
- 1 ECS: system disk 40 GB (GPSSD) + data disk 250 GB attached
- Charging: prePaid monthly by default (period 1)
- Database credentials: MySQL root password, WordPress DB user (default wordpressuser) and password — all user inputs, sensitive

## Application deployment entry
- Install script managed by the release platform; formal version uses the platform placeholder, test version uses {{userdata_url}}
- Script parameters: EIP, database credentials

## Outputs
- WordPress login note: wait about 20-30 minutes, then visit http://<EIP>

## Deliverables
- Formal: build-a-personal-website-based-on-wordpress.tf
- Test: build-a-personal-website-based-on-wordpress-test.tf
