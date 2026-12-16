# 🚗 VehicleAssist — Roadside Vehicle Assistance Platform

A full-stack roadside vehicle assistance application that helps users request support during vehicle breakdowns, connect with mechanics, and manage service bookings.

The application is containerized using Docker and Docker Compose and deployed on an AWS EC2 Ubuntu instance.

This project demonstrates practical implementation of **three-tier architecture, Docker containerization, container networking, Nginx reverse proxying, persistent database storage, AWS EC2 deployment, and Terraform-based infrastructure management.**

---

## 📌 Table of Contents

1. [Project Overview](#-project-overview)
2. [Application Features](#-application-features)
3. [System Architecture](#-system-architecture)
4. [Application Request Flow](#-application-request-flow)
5. [Docker Container Configuration](#-docker-container-configuration)
6. [Technology Stack](#-technology-stack)
7. [Project Structure](#-project-structure)
8. [AWS EC2 Deployment](#-aws-ec2-deployment)
9. [Docker Commands](#-docker-commands)
10. [Networking and Port Configuration](#-networking-and-port-configuration)
11. [Database and Persistent Storage](#-database-and-persistent-storage)
12. [Application Screenshots](#-application-screenshots)
13. [Security Considerations](#-security-considerations)
14. [Future Improvements](#-future-improvements)
15. [Author](#-author)

---

## 📖 Project Overview

VehicleAssist is designed to provide roadside assistance when a vehicle breaks down.

Users can register an account, verify their email through a six-digit OTP, submit vehicle breakdown requests, and manage their bookings through a user dashboard.

The application also provides an administration portal for viewing application statistics and managing staff and bookings.

The application is deployed on an AWS EC2 Ubuntu instance using Docker Compose.

The application consists of three main services:

- **Frontend:** Nginx serves the frontend application.
- **Backend:** Python Flask application running through Gunicorn.
- **Database:** MySQL stores application information.

Each service runs in its own Docker container and communicates through a custom Docker bridge network.

---

## ✨ Application Features

### 👤 User Portal

- User registration with name, email, phone number, and password.
- Email verification using a six-digit OTP.
- User authentication and login.
- User dashboard.
- Vehicle breakdown assistance requests.
- Problem type and issue description.
- Breakdown address submission.
- Optional location coordinates.
- Booking history and status tracking.
- Cancellation of pending bookings.

### 🛠️ Mechanic / Staff Workflow

- Separate staff login.
- Staff dashboard.
- Job and booking management.
- Booking acceptance.
- Booking resolution and completion workflow.

### 🔐 Admin Portal

- Separate administrator login.
- Administrative dashboard.
- Application statistics.
- Staff management.
- Booking management.
- Booking cancellation.

---

## 🏗️ System Architecture

The application follows a three-tier architecture.

### Architecture Diagram

```text
                    USER / BROWSER
                          |
                          |
                    HTTP Request
                          |
                          v
              +-----------------------+
              |       AWS EC2         |
              |     Ubuntu Server     |
              |                       |
              |   Docker Compose      |
              |                       |
              |  +-----------------+  |
              |  |    FRONTEND     |  |
              |  |                 |  |
              |  |     NGINX       |  |
              |  |   Container     |  |
              |  |                 |  |
              |  |   Port :80      |  |
              |  +--------+--------+  |
              |           |           |
              |           | API       |
              |           | Requests  |
              |           v           |
              |  +-----------------+  |
              |  |     BACKEND     |  |
              |  |                 |  |
              |  |  Python Flask   |  |
              |  |    Gunicorn     |  |
              |  |                 |  |
              |  |   Port :5000    |  |
              |  +--------+--------+  |
              |           |           |
              |           | SQL       |
              |           | Queries   |
              |           v           |
              |  +-----------------+  |
              |  |    DATABASE     |  |
              |  |                 |  |
              |  |      MySQL      |  |
              |  |                 |  |
              |  |   Port :3306    |  |
              |  +-----------------+  |
              |                       |
              +-----------------------+

                Docker Bridge Network
```

### Architecture Explanation

**1. Frontend Layer**

- Nginx serves HTML, CSS, and JavaScript files.
- Nginx acts as a reverse proxy.
- It forwards API requests to the backend container.

**2. Backend Layer**

- Python Flask handles application logic.
- Gunicorn acts as the WSGI application server.
- Backend communicates with MySQL to store and retrieve application data.

**3. Database Layer**

- MySQL stores user information, bookings, and application data.
- The database is accessible to the backend through the internal Docker network.

---

## 🔄 Application Request Flow

When a user accesses the application:

1. The user opens the EC2 public IP address on port `8080`.
2. Docker forwards host port `8080` to frontend container port `80`.
3. Nginx receives the request.
4. Nginx serves the frontend pages and static files.
5. When the frontend makes an API request, Nginx forwards it to the backend.
6. Flask processes the request.
7. The backend communicates with MySQL through the Docker network.
8. MySQL returns the required data.
9. The backend sends the response back through Nginx to the browser.

---

## 🐳 Docker Container Configuration

The application uses three separate containers.

| Service | Container Name | Internal Port | Host Port |
|---|---|---:|---:|
| Frontend | vehicle-assistance-frontend | 80 | 8080 |
| Backend | vehicle-assistance-backend | 5000 | Not published |
| Database | vehicle-assistance-db | 3306 | Not published |

### Frontend Container

- Runs Nginx.
- Serves frontend files.
- Exposes container port `80`.
- Host port `8080` is mapped to container port `80`.

Port mapping:

```yaml
ports:
  - "8080:80"
```

### Backend Container

- Runs Python Flask through Gunicorn.
- Listens on port `5000`.
- Receives API requests from Nginx.
- Communicates with MySQL.

The backend port is not published to the EC2 host.

### Database Container

- Runs MySQL 8.
- Listens on port `3306`.
- Receives database connections from the backend.
- Uses persistent storage.

The database port is also not published to the EC2 host.

---

## 🌐 Networking and Port Configuration

The containers are connected through a custom Docker bridge network.

```text
             EC2 PUBLIC IP
                   |
                   |
              Port 8080
                   |
                   v
          +----------------+
          |    FRONTEND    |
          |     NGINX      |
          |     Port 80    |
          +-------+--------+
                  |
                  | Docker Network
                  |
                  v
          +----------------+
          |    BACKEND     |
          |  Flask/Gunicorn|
          |    Port 5000   |
          +-------+--------+
                  |
                  | Docker Network
                  |
                  v
          +----------------+
          |    MYSQL       |
          |    Port 3306   |
          +----------------+
```

### Why is only port 8080 accessible externally?

The frontend is the entry point for users.

Users access:

```text
http://EC2_PUBLIC_IP:8080
```

Nginx forwards API requests to the backend internally.

Therefore, users do not need direct access to:

```text
EC2_PUBLIC_IP:5000
```

Similarly, MySQL does not need to be accessible through:

```text
EC2_PUBLIC_IP:3306
```

This reduces unnecessary public exposure.

---

## 🛠️ Technology Stack

| Category | Technology |
|---|---|
| Frontend | HTML, CSS, JavaScript |
| Web Server | Nginx |
| Reverse Proxy | Nginx |
| Backend | Python, Flask |
| WSGI Server | Gunicorn |
| Database | MySQL 8 |
| Containerization | Docker |
| Container Orchestration | Docker Compose |
| Container Networking | Docker Bridge Network |
| Persistent Storage | Docker Named Volume |
| Cloud Platform | AWS |
| Cloud Compute | AWS EC2 |
| Infrastructure as Code | Terraform |
| Operating System | Ubuntu Linux |
| Version Control | Git and GitHub |

---

## 📁 Project Structure

```text
sf_3-Tier-Project/
│
├── backend/
│   ├── Dockerfile
│   ├── requirements.txt
│   ├── app.py
│   ├── routes/
│   └── modules/
│
├── frontend/
│   ├── Dockerfile
│   ├── nginx.conf
│   ├── css/
│   ├── js/
│   └── pages/
│
├── database/
│
├── terraform/
│   ├── main.tf
│   ├── provider.tf
│   ├── variables.tf
│   └── outputs.tf
│
├── screenshots/
│   ├── application/
│   ├── architecture/
│   ├── docker/
│   └── infrastructure/
│
├── archive/
│
├── docker-compose.yaml
├── .dockerignore
├── .env.example
├── backend_audit.py
├── frontend_audit.py
└── README.md
```

*This is a representative structure; individual files may vary depending on the current repository version.*

---

## ☁️ AWS EC2 Deployment

The application is deployed on an AWS EC2 Ubuntu instance.

### Deployment Overview

1. Launch an Ubuntu EC2 instance.
2. Configure the required security group rules.
3. Connect to the EC2 instance using SSH.
4. Install Docker and Docker Compose.
5. Transfer or clone the project files.
6. Configure application environment variables.
7. Build Docker images.
8. Start containers using Docker Compose.
9. Verify container health.
10. Access the application through the EC2 public IP.

### Connect to EC2

```bash
ssh -i your-key.pem ubuntu@EC2_PUBLIC_IP
```

### Navigate to the Project

```bash
cd ~/sf_3-Tier-Project
```

### Build and Start Containers

```bash
docker compose up -d --build
```

### Verify Running Containers

```bash
docker ps
```

### Access the Application

```text
http://EC2_PUBLIC_IP:8080
```

Replace `EC2_PUBLIC_IP` with your actual EC2 public IP address.

---

## 🐳 Docker Commands

The following commands are useful for managing the application.

### Build and Start

```bash
docker compose up -d --build
```

Builds the images and starts all services in detached mode.

### Check Running Containers

```bash
docker ps
```

Displays running containers.

### Check All Containers

```bash
docker ps -a
```

Displays running and stopped containers.

### Check Compose Services

```bash
docker compose ps
```

Displays the status of Compose services.

### View Logs

```bash
docker compose logs -f
```

### View Individual Service Logs

```bash
docker compose logs -f frontend
docker compose logs -f backend
docker compose logs -f database
```

### Stop Containers

```bash
docker compose stop
```

### Stop and Remove Containers

```bash
docker compose down
```

### Inspect Docker Networks

```bash
docker network ls
```

### Inspect Docker Volumes

```bash
docker volume ls
```

---

## 💾 Database and Persistent Storage

MySQL is deployed as a separate Docker container.

The backend connects to the database using the Docker Compose service name.

Example environment configuration:

```env
DB_HOST=database
DB_PORT=3306
```

Here:

- `DB_HOST=database` refers to the database service name.
- `DB_PORT=3306` is the MySQL internal port.

Docker Compose provides service discovery between containers on the same network.

A Docker named volume is used for persistent database storage so that database data can survive container recreation.

---

## 📸 Application Screenshots

The following screenshots demonstrate the application's interface and functionality.

### 1. Application Homepage

![VehicleAssist Homepage](screenshots/application/06-homepage.webp)

### 2. User Registration

![User Registration](screenshots/application/05-user-registration.webp)

### 3. Email OTP Verification

![Email OTP Verification](screenshots/application/04-email-otp-verification.webp)

### 4. User Dashboard — Empty Bookings

![User Dashboard Empty](screenshots/application/01-user-dashboard-empty.webp)

### 5. Book a Mechanic

![Book a Mechanic](screenshots/application/03-book-mechanic.webp)

### 6. User Dashboard — Pending Booking

![User Dashboard Pending Booking](screenshots/application/02-user-dashboard-booking-pending.webp)

### 7. Admin Dashboard

![Admin Dashboard](screenshots/application/07-admin-dashboard.webp)

### 8. AWS EC2 Deployment

![AWS EC2 Deployment](screenshots/application/08-ec2.webp)

### 9. Docker Containers

![Docker Containers](screenshots/application/09-containers.webp)

---

## 🔒 Security Considerations

The following security practices are relevant to this deployment:

- Keep MySQL port `3306` unpublished to the public internet.
- Keep backend port `5000` unpublished when API traffic is routed through Nginx.
- Restrict SSH port `22` to trusted IP addresses.
- Never commit `.env` files containing real credentials.
- Never upload AWS private keys to GitHub.
- Keep sensitive Terraform state files out of public repositories.
- Use environment variables for application secrets.
- Configure HTTPS and valid TLS certificates before production use.

---

## 🚀 Future Improvements

Potential improvements for the project include:

- Implement a CI/CD pipeline using Jenkins or GitHub Actions.
- Add automated code-quality checks.
- Scan Docker images using Trivy.
- Push container images to Amazon ECR.
- Configure HTTPS using a domain and TLS certificate.
- Implement centralized logging and monitoring.
- Configure automated database backups.
- Explore deployment using Amazon ECS or Kubernetes.
- Implement automated infrastructure provisioning through Terraform.

---

## 👨‍💻 Author

**Adarsh Shinde**

BCA Graduate | Aspiring DevOps Engineer

**Technical Interests:**

- DevOps Engineering
- Cloud Computing
- AWS
- Docker and Docker Compose
- Linux
- Terraform
- CI/CD Automation
- Kubernetes

---

⭐ If you find this project useful, feel free to explore the repository.

*This project demonstrates practical experience in containerizing, deploying, and managing a multi-container web application on AWS EC2.*