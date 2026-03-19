HAUPokemon Monster's App
Holy Angel University — School of Computing
6CloudCom Final Project

Project Overview
HAUPokemon Monster's App is a location-based mobile application inspired by the Pokémon GO concept, built as a cloud computing final project for Holy Angel University's School of Computing. The application demonstrates real-world cloud infrastructure deployment on Amazon Web Services (AWS), enabling players to register, explore their surroundings, detect nearby monsters using GPS, and compete on a global leaderboard — all powered by a secure, scalable cloud backend.

Cloud Infrastructure
The entire backend infrastructure is hosted on AWS, utilizing a multi-region architecture that separates the web server and database server across two different AWS regions to demonstrate VPC Peering, network security, and cloud automation.
Amazon EC2 (Elastic Compute Cloud)
Two EC2 instances were provisioned to host the application backend:
Web Server — eu-west-3 (Paris)

Instance Type: t3.micro
Operating System: Amazon Linux 2023
Hosts the PHP REST API backend
Handles all HTTP requests from the mobile application
Manages JWT authentication and business logic
Executes AWS CLI commands for EC2 automation management
Protected by Tailscale VPN — only VPN-connected devices can access the server

Database Server — us-east-1 (N. Virginia)

Instance Type: t3.micro
Operating System: Amazon Linux 2023
Hosts the MariaDB database engine
Stores all application data including players, monsters, catches, and locations
Accessible only through VPC Peering — never exposed to the public internet
Secured by security group rules that only allow traffic from the Paris VPC CIDR

Amazon VPC (Virtual Private Cloud)
Two separate VPCs were created across different AWS regions:
hau-web-vpc — eu-west-3 (Paris)

CIDR: 10.1.0.0/16
Hosts the web server EC2 instance
Internet Gateway attached for public SSH and Tailscale VPN access
Route table configured for VPC Peering traffic to N. Virginia

hau-db-vpc — us-east-1 (N. Virginia)

CIDR: 10.0.0.0/16
Hosts the database server EC2 instance
Route table configured for VPC Peering traffic from Paris
Security group restricts MySQL port 3306 to Paris VPC CIDR only

VPC Peering
A cross-region VPC Peering connection was established between the Paris web server VPC and the N. Virginia database VPC. This allows the web server to communicate with the database using private IP addresses over AWS's internal network without any traffic traversing the public internet. This setup provides:

Low latency private connectivity between regions
Enhanced security with no public database exposure
Cost-effective internal AWS network traffic

AWS IAM (Identity and Access Management)
An IAM Role named hau-webserver-role was created and attached to the Paris EC2 web server instance. This role grants the web server permission to manage EC2 instances programmatically using the AWS CLI without requiring hardcoded credentials. The role includes the following permissions:

ec2:DescribeInstances — Monitor instance status
ec2:StartInstances — Start EC2 instances remotely
ec2:StopInstances — Stop EC2 instances remotely

This IAM role powers the EC2 Automation Management feature in the mobile app, allowing administrators to start and stop both EC2 instances directly from their phone.
Security Groups
Two security groups were configured to control network traffic:
hau-web-sg (Paris)

Port 22 (SSH) — Admin access only
Port 80 (HTTP) — Tailscale VPN range 100.64.0.0/10 only
Port 443 (HTTPS) — Tailscale VPN range 100.64.0.0/10 only

hau-db-sg (N. Virginia)

Port 22 (SSH) — Admin access only
Port 3306 (MySQL) — Paris VPC CIDR 10.1.0.0/16 only


Application Features
Player Management (CRUD)
Full Create, Read, Update, and Delete functionality for player accounts. Players can register with a unique username and password, and manage their profiles within the application.
Monster Management (CRUD)
Administrators can create, edit, and delete monsters with full GPS spawn location configuration. Each monster has a spawn latitude, longitude, and radius that determines the catchable zone. Monsters can be registered with photos captured directly from the device camera or selected from the gallery.
GPS-Based Monster Detection
Using the device GPS, the app scans for monsters registered within the player's current coordinates and spawn radius. When a monster is detected, the phone triggers a Pokémon-style alert including screen flash, haptic vibration, and torch flashlight activation for 5 seconds.
Monster Map
An interactive map powered by OpenStreetMap displays all registered monsters and their spawn radius zones. Players can tap on any monster marker to view its details including type, coordinates, and spawn radius. The map also shows the player's current GPS location in real time.
Top 10 Leaderboard
A real-time leaderboard displays the top 10 players ranked by the number of monsters they have caught, featuring a podium display for the top 3 players.
EC2 Automation Management
Administrators can monitor and control both EC2 instances directly from the mobile application. The EC2 management screen features a live monitoring indicator that auto-refreshes every 15 seconds, an animated ON/OFF toggle switch for each instance, real-time instance state display showing ONLINE or OFFLINE status, and start/stop controls with confirmation dialogs.

Technology Stack
LayerTechnologyMobile AppFlutter (Dart)Backend APIPHP 8 REST APIDatabaseMariaDB on Amazon Linux 2023Web ServerApache HTTP Server on Amazon Linux 2023Cloud PlatformAmazon Web Services (AWS)ComputeAmazon EC2 (t3.micro)NetworkingAmazon VPC, VPC Peering, Security GroupsAccess ControlAWS IAM Roles and PoliciesVPNTailscale (Zero-config VPN)AuthenticationJWT (JSON Web Tokens)MapsOpenStreetMap via flutter_mapGPSGeolocator (Flutter)State ManagementProvider (Flutter)

Network Architecture
Mobile App (Tailscale VPN Required)
          │
          │ HTTP port 80
          │ Tailscale IP 100.82.128.24
          ▼
┌─────────────────────────────┐
│   Web Server (Paris)        │
│   Amazon EC2 t3.micro       │
│   eu-west-3                 │
│   Apache + PHP 8 REST API   │
│   IAM Role: EC2 Management  │
└─────────────┬───────────────┘
              │
              │ MySQL port 3306
              │ Private IP 10.0.1.x
              │ VPC Peering
              ▼
┌─────────────────────────────┐
│   Database Server           │
│   (N. Virginia)             │
│   Amazon EC2 t3.micro       │
│   us-east-1                 │
│   MariaDB                   │
│   haumonstersDB             │
└─────────────────────────────┘

Security Highlights

VPN-Only Access — The web server is completely inaccessible without an active Tailscale VPN connection enforced at both the security group level and application level
Private Database — The database server has no public-facing endpoints and is only reachable through VPC Peering from the web server's private IP
JWT Authentication — All API endpoints are protected with JSON Web Token authentication
IAM Role-Based Access — EC2 management uses IAM roles instead of hardcoded AWS credentials
Security Groups — Granular inbound rules restrict access to specific IP ranges and ports only


Holy Angel University — School of Computing
6CloudCom Final Project
