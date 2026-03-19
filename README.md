# HAUPokemon Monster's App

> **Holy Angel University — School of Computing**
> 6CloudCom Final Project

---

## 📋 Table of Contents

- [Project Overview](#project-overview)
- [Cloud Infrastructure](#cloud-infrastructure)
- [Application Features](#application-features)
- [Technology Stack](#technology-stack)
- [Network Architecture](#network-architecture)
- [Security Highlights](#security-highlights)
- [Setup Guide](#setup-guide)
- [API Endpoints](#api-endpoints)

---

## Project Overview

HAUPokemon Monster's App is a location-based mobile application inspired by the Pokémon GO concept, built as a cloud computing final project for Holy Angel University's School of Computing. The application demonstrates real-world cloud infrastructure deployment on Amazon Web Services (AWS), enabling players to register, explore their surroundings, detect nearby monsters using GPS, and compete on a global leaderboard — all powered by a secure, scalable cloud backend.

---

## Cloud Infrastructure

The entire backend infrastructure is hosted on AWS, utilizing a multi-region architecture that separates the web server and database server across two different AWS regions to demonstrate VPC Peering, network security, and cloud automation.

---

### 🖥️ Amazon EC2 (Elastic Compute Cloud)

Two EC2 instances were provisioned to host the application backend:

#### Web Server — `eu-west-3` (Paris)

| Property | Value |
|----------|-------|
| Instance Type | t3.micro |
| OS | Amazon Linux 2023 |
| Region | eu-west-3 (Paris) |
| Role | PHP REST API Backend |

- Hosts the PHP REST API backend
- Handles all HTTP requests from the mobile application
- Manages JWT authentication and business logic
- Executes AWS CLI commands for EC2 automation management
- Protected by Tailscale VPN — only VPN-connected devices can access the server

#### Database Server — `us-east-1` (N. Virginia)

| Property | Value |
|----------|-------|
| Instance Type | t3.micro |
| OS | Amazon Linux 2023 |
| Region | us-east-1 (N. Virginia) |
| Role | MariaDB Database Engine |

- Hosts the MariaDB database engine
- Stores all application data including players, monsters, catches, and locations
- Accessible only through VPC Peering — never exposed to the public internet
- Secured by security group rules that only allow traffic from the Paris VPC CIDR

---

### 🌐 Amazon VPC (Virtual Private Cloud)

Two separate VPCs were created across different AWS regions:

#### hau-web-vpc — `eu-west-3` (Paris)

| Property | Value |
|----------|-------|
| CIDR | 10.1.0.0/16 |
| Subnet | 10.1.1.0/24 |
| Internet Gateway | hau-web-igw |

- Hosts the web server EC2 instance
- Internet Gateway attached for public SSH and Tailscale VPN access
- Route table configured for VPC Peering traffic to N. Virginia

#### hau-db-vpc — `us-east-1` (N. Virginia)

| Property | Value |
|----------|-------|
| CIDR | 10.0.0.0/16 |
| Subnet | 10.0.1.0/24 |
| Internet Gateway | hau-db-igw |

- Hosts the database server EC2 instance
- Route table configured for VPC Peering traffic from Paris
- Security group restricts MySQL port `3306` to Paris VPC CIDR only

---

### 🔗 VPC Peering

A cross-region VPC Peering connection was established between the Paris web server VPC and the N. Virginia database VPC. This allows the web server to communicate with the database using **private IP addresses** over AWS's internal network without any traffic traversing the public internet.

```
hau-web-vpc (eu-west-3)  <──── VPC Peering ────>  hau-db-vpc (us-east-1)
    10.1.0.0/16                                        10.0.0.0/16
```

**Benefits:**
- Low latency private connectivity between regions
- Enhanced security with no public database exposure
- Cost-effective internal AWS network traffic

---

### 🔐 AWS IAM (Identity and Access Management)

An IAM Role named `hau-webserver-role` was created and attached to the Paris EC2 web server instance. This role grants the web server permission to manage EC2 instances programmatically using the AWS CLI **without requiring hardcoded credentials**.

**Permissions granted:**

| Permission | Purpose |
|-----------|---------|
| `ec2:DescribeInstances` | Monitor instance status |
| `ec2:StartInstances` | Start EC2 instances remotely |
| `ec2:StopInstances` | Stop EC2 instances remotely |

This IAM role powers the **EC2 Automation Management** feature in the mobile app, allowing administrators to start and stop both EC2 instances directly from their phone.

---

### 🔒 Security Groups

#### hau-web-sg (Paris — eu-west-3)

| Type | Protocol | Port | Source | Purpose |
|------|----------|------|--------|---------|
| SSH | TCP | 22 | Admin IP only | Server administration |
| HTTP | TCP | 80 | 100.64.0.0/10 | Tailscale VPN users only |
| HTTPS | TCP | 443 | 100.64.0.0/10 | Tailscale VPN users only |

#### hau-db-sg (N. Virginia — us-east-1)

| Type | Protocol | Port | Source | Purpose |
|------|----------|------|--------|---------|
| SSH | TCP | 22 | Admin IP only | Server administration |
| MySQL | TCP | 3306 | 10.1.0.0/16 | Web server via VPC Peering only |

---

## Application Features

### 👤 Player Management (CRUD)
Full Create, Read, Update, and Delete functionality for player accounts. Players can register with a unique username and password, and manage their profiles within the application.

### 🐉 Monster Management (CRUD)
Administrators can create, edit, and delete monsters with full GPS spawn location configuration. Each monster has a spawn latitude, longitude, and radius that determines the catchable zone. Monsters can be registered with photos captured directly from the device camera or selected from the gallery.

### 📍 GPS-Based Monster Detection
Using the device GPS, the app scans for monsters registered within the player's current coordinates and spawn radius. When a monster is detected, the phone triggers a Pokémon-style alert including:
- 🔴 Red screen flash
- 📳 Haptic vibration pattern
- 🔦 Torch flashlight activation for 5 seconds
- 🔊 Alarm sound

### 🗺️ Monster Map
An interactive map powered by OpenStreetMap displays all registered monsters and their spawn radius zones. Players can tap on any monster marker to view its details including type, coordinates, and spawn radius. The map also shows the player's current GPS location in real time.

### 🏆 Top 10 Leaderboard
A real-time leaderboard displays the top 10 players ranked by the number of monsters they have caught, featuring a podium display for the top 3 players.

### ☁️ EC2 Automation Management
Administrators can monitor and control both EC2 instances directly from the mobile application:
- 🟢 Live monitoring indicator with auto-refresh every 15 seconds
- 🔘 Animated ON/OFF toggle switch for each instance
- 📊 Real-time instance state — ONLINE / OFFLINE / STARTING / STOPPING
- ⏱️ Last updated timestamp and countdown to next refresh
- ✅ Start/Stop controls with confirmation dialogs

---

## Technology Stack

| Layer | Technology |
|-------|-----------|
| Mobile App | Flutter (Dart) |
| Backend API | PHP 8 REST API |
| Database | MariaDB on Amazon Linux 2023 |
| Web Server | Apache HTTP Server on Amazon Linux 2023 |
| Cloud Platform | Amazon Web Services (AWS) |
| Compute | Amazon EC2 (t3.micro) |
| Networking | Amazon VPC, VPC Peering, Security Groups |
| Access Control | AWS IAM Roles and Policies |
| VPN | Tailscale (Zero-config VPN) |
| Authentication | JWT (JSON Web Tokens) |
| Maps | OpenStreetMap via flutter_map |
| GPS | Geolocator (Flutter) |
| State Management | Provider (Flutter) |

---

## Network Architecture

```
╔══════════════════════════════════════════════════════╗
║           Mobile App (Android / iOS)                 ║
║           Tailscale VPN Required                     ║
╚══════════════════════╦═══════════════════════════════╝
                       ║
                       ║ HTTP port 80
                       ║ Tailscale IP 100.82.128.24
                       ║
╔══════════════════════╩═══════════════════════════════╗
║         Web Server (Paris — eu-west-3)               ║
║         Amazon EC2 t3.micro                          ║
║         Amazon Linux 2023                            ║
║         Apache + PHP 8 REST API                      ║
║         IAM Role: hau-webserver-role                 ║
║         Private IP: 10.1.1.71                        ║
╚══════════════════════╦═══════════════════════════════╝
                       ║
                       ║ MySQL port 3306
                       ║ Private IP 10.0.1.x
                       ║ VPC Peering (cross-region)
                       ║
╔══════════════════════╩═══════════════════════════════╗
║       Database Server (N. Virginia — us-east-1)      ║
║       Amazon EC2 t3.micro                            ║
║       Amazon Linux 2023                              ║
║       MariaDB                                        ║
║       Database: haumonstersDB                        ║
║       Private IP: 10.0.1.224                         ║
╚══════════════════════════════════════════════════════╝
```

---

## Security Highlights

| Security Feature | Implementation |
|-----------------|---------------|
| VPN-Only Access | Web server only accessible via Tailscale VPN `100.64.0.0/10` |
| Private Database | Database has no public endpoints — VPC Peering only |
| JWT Authentication | All API endpoints protected with JSON Web Tokens |
| IAM Role-Based Access | EC2 management uses IAM roles — no hardcoded credentials |
| Security Groups | Granular inbound rules restrict access to specific IPs and ports |
| No Direct DB Access | Only the web server can reach the database via private IP |

---

## Setup Guide

### Prerequisites
- AWS Account
- Flutter SDK installed
- Android Studio
- Tailscale account

### 1. Database Server Setup (us-east-1)

```bash
# SSH into DB server
ssh -i "HauDatabaseServer.pem" ec2-user@<DB_PUBLIC_IP>

# Install MariaDB
sudo dnf install mariadb105-server -y
sudo systemctl start mariadb
sudo systemctl enable mariadb

# Run setup script
sudo mysql << 'EOF'
CREATE DATABASE haumonstersDB CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'dbuser'@'%' IDENTIFIED BY 'YourPassword!';
GRANT ALL PRIVILEGES ON haumonstersDB.* TO 'dbuser'@'%';
FLUSH PRIVILEGES;
EOF
```

### 2. Web Server Setup (eu-west-3)

```bash
# SSH into web server
ssh -i "HauWebServer.pem" ec2-user@<WEB_PUBLIC_IP>

# Install Apache and PHP
sudo dnf install httpd php php-mysqlnd php-json php-mbstring -y
sudo systemctl start httpd
sudo systemctl enable httpd

# Deploy API
sudo mkdir -p /var/www/html/api
sudo nano /var/www/html/api/index.php
```

### 3. VPC Peering

1. Go to **VPC → Peering Connections → Create Peering Connection**
2. Requester: `hau-web-vpc` (Paris)
3. Accepter: `hau-db-vpc` (N. Virginia)
4. Accept the request in us-east-1
5. Update route tables on both sides

### 4. Tailscale VPN

```bash
# Install on web server
curl -fsSL https://tailscale.com/install.sh | sh
sudo systemctl enable --now tailscaled
sudo tailscale up
```

### 5. Flutter App

```bash
# Update baseUrl in lib/utils/app_theme.dart
static const String baseUrl = 'http://<TAILSCALE_IP>/api';

# Build APK
flutter clean
flutter pub get
flutter build apk --release
```

---

## API Endpoints

| Method | Endpoint | Auth | Description |
|--------|----------|------|-------------|
| POST | `/api/auth/register` | ❌ | Register new player |
| POST | `/api/auth/login` | ❌ | Login and get JWT token |
| GET | `/api/players` | ✅ | Get all players |
| POST | `/api/players` | ✅ | Create player |
| PUT | `/api/players/{id}` | ✅ | Update player |
| DELETE | `/api/players/{id}` | ✅ | Delete player |
| GET | `/api/monsters` | ✅ | Get all monsters |
| POST | `/api/monsters` | ✅ | Create monster |
| PUT | `/api/monsters/{id}` | ✅ | Update monster |
| DELETE | `/api/monsters/{id}` | ✅ | Delete monster |
| POST | `/api/monsters/detect` | ✅ | Detect nearby monsters |
| POST | `/api/catches` | ✅ | Record monster catch |
| GET | `/api/catches/player/{id}` | ✅ | Get player catch history |
| GET | `/api/leaderboard` | ✅ | Get top 10 leaderboard |
| GET | `/api/locations` | ✅ | Get all locations |
| GET | `/api/ec2/status` | ✅ | Get EC2 instance status |
| POST | `/api/ec2/start` | ✅ | Start EC2 instance |
| POST | `/api/ec2/stop` | ✅ | Stop EC2 instance |

---

## Database Schema

```sql
-- Players
CREATE TABLE playerstbl (
  player_id   INT(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  player_name VARCHAR(150)     NOT NULL,
  username    VARCHAR(100)     NOT NULL UNIQUE,
  password    VARCHAR(255)     NOT NULL,
  created_at  DATETIME         DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (player_id)
);

-- Monsters
CREATE TABLE monsterstbl (
  monster_id          INT(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  monster_name        VARCHAR(100)     NOT NULL,
  monster_type        VARCHAR(100)     NOT NULL,
  spawn_latitude      DECIMAL(10,7)    NOT NULL,
  spawn_longitude     DECIMAL(10,7)    NOT NULL,
  spawn_radius_meters DECIMAL(10,2)    NOT NULL DEFAULT 100.00,
  picture_url         VARCHAR(500)     NULL,
  PRIMARY KEY (monster_id)
);

-- Locations
CREATE TABLE locationstbl (
  location_id   INT(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  location_name VARCHAR(100)     NOT NULL,
  PRIMARY KEY (location_id)
);

-- Monster Catches
CREATE TABLE monster_catchestbl (
  catch_id       INT(10) UNSIGNED NOT NULL AUTO_INCREMENT,
  player_id      INT(10) UNSIGNED NOT NULL,
  monster_id     INT(10) UNSIGNED NOT NULL,
  location_id    INT(10) UNSIGNED NOT NULL,
  latitude       DECIMAL(10,7)    NOT NULL,
  longitude      DECIMAL(10,7)    NOT NULL,
  catch_datetime DATETIME         DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (catch_id)
);
```

---

<div align="center">

**Holy Angel University — School of Computing**

*6CloudCom Final Project*

![AWS](https://img.shields.io/badge/AWS-EC2%20%7C%20VPC%20%7C%20IAM-orange)
![Flutter](https://img.shields.io/badge/Flutter-Dart-blue)
![PHP](https://img.shields.io/badge/Backend-PHP%208-purple)
![MariaDB](https://img.shields.io/badge/Database-MariaDB-teal)
![Tailscale](https://img.shields.io/badge/VPN-Tailscale-black)

</div>
