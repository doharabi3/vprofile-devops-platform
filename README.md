# VProfile On-Premises DevOps Platform

A hands-on on-premises DevOps project that demonstrates multi-tier infrastructure deployment, CI/CD automation, application deployment, and infrastructure monitoring using Vagrant, VirtualBox, Jenkins, and Nagios.

The project uses a manually provisioned infrastructure environment and introduces an automated CI/CD workflow to build, package, and deploy the VProfile application to a Tomcat application server.

---

## Table of Contents

- [Project Overview](#project-overview)
- [Architecture](#architecture)
- [Infrastructure](#infrastructure)
- [Technology Stack](#technology-stack)
- [CI/CD Pipeline](#cicd-pipeline)
- [Deployment Strategy](#deployment-strategy)
- [Infrastructure Monitoring](#infrastructure-monitoring)
- [Repository Structure](#repository-structure)
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
- [Access Points](#access-points)
- [Security Considerations](#security-considerations)
- [Current Implementation and Future Improvements](#current-implementation-and-future-improvements)

---

## Project Overview

This project implements an on-premises, multi-tier environment for hosting and operating the VProfile application.

It brings together infrastructure management, continuous integration, automated deployment, and infrastructure monitoring.

The main objectives are to:

- Build a multi-VM environment using Vagrant and VirtualBox.
- Separate web, application, messaging, caching, database, and monitoring responsibilities.
- Build and package the application through a Jenkins CI/CD pipeline.
- Deploy the generated WAR artifact to Apache Tomcat using SSH and SCP.
- Maintain deployment backups and attempt rollback when deployment fails.
- Monitor infrastructure availability and service health through Nagios Core.
- Apply basic operational and security practices across the deployment workflow.

**Provisioning approach:** Infrastructure creation is managed by Vagrant, while the initial installation and configuration of the services are performed manually. The CI/CD deployment process is automated through Jenkins.

---

## Architecture

The environment consists of six virtual machines connected through a private network.

### High-Level Architecture

```mermaid
flowchart TB
    User["Application User"]
    Web["web01<br/>Nginx<br/>192.168.56.11"]
    App["app01<br/>Apache Tomcat 9<br/>192.168.56.12"]

    DB["db01<br/>Database Server<br/>192.168.56.15"]
    MQ["rmq01<br/>RabbitMQ<br/>192.168.56.13"]
    Cache["mc01<br/>Memcached<br/>192.168.56.14"]

    User --> Web
    Web --> App
    App --> DB
    App --> MQ
    App --> Cache

    subgraph Monitoring["monitor01 - 192.168.56.16"]
        Jenkins["Jenkins Controller"]
        Nagios["Nagios Core"]
    end

    Agent["Windows Jenkins Agent"]
    GitHub["GitHub Repository"]

    GitHub --> Agent
    Agent <-->|Pipeline communication| Jenkins
    Agent -->|SSH / SCP| App
    Nagios -.->|Infrastructure monitoring| Web
    Nagios -.->|Infrastructure monitoring| App
    Nagios -.->|Infrastructure monitoring| DB
    Nagios -.->|Infrastructure monitoring| MQ
    Nagios -.->|Infrastructure monitoring| Cache
```

The diagram represents the intended application and CI/CD topology. The application-service connections are logical architecture relationships; the infrastructure and monitoring configurations are documented separately in their respective directories.

### Main Infrastructure Layers

| Layer | Component | Responsibility |
|---|---|---|
| Web | Nginx | Web server and application entry point |
| Application | Apache Tomcat | Hosts the VProfile Java application |
| Messaging | RabbitMQ | Message broker |
| Caching | Memcached | In-memory caching |
| Database | Database Server | Application data storage |
| Operations | Jenkins | CI/CD orchestration |
| Monitoring | Nagios Core | Infrastructure and service monitoring |

---

## Infrastructure

### Virtual Machine Configuration

| VM Name | Role | Operating System | Private IP | RAM |
|---|---|---|---|---:|
| web01 | Nginx Web Server | Ubuntu 22.04 | `192.168.56.11` | 768 MB |
| app01 | Apache Tomcat Application Server | CentOS Stream 9 | `192.168.56.12` | 3072 MB |
| rmq01 | RabbitMQ Message Broker | CentOS Stream 9 | `192.168.56.13` | 1024 MB |
| mc01 | Memcached Server | CentOS Stream 9 | `192.168.56.14` | 768 MB |
| db01 | Database Server | CentOS Stream 9 | `192.168.56.15` | 1536 MB |
| monitor01 | Jenkins Controller and Nagios Monitoring | Ubuntu 22.04 | `192.168.56.16` | 2048 MB |

**Total configured memory:** 9 GB
**monitor01 CPU allocation:** 2 virtual CPUs

### Virtualization and Networking

- **Virtualization provider:** Oracle VirtualBox
- **Infrastructure management:** Vagrant
- **Private network:** `192.168.56.0/24`
- **Hostname management:** Vagrant Hostmanager plugin
- **VM operation:** Headless mode
- **Vagrant boot timeout:** 600 seconds

The Vagrant configuration is located at:

```text
infrastructure/vagrant/Manual_provisioning_WinMacIntel/
```

The Vagrantfile defines the virtual machines, their base boxes, hostnames, network addresses, and resource allocations.

> **Important:** The current Vagrant configuration creates and manages the virtual machines. It does not automatically install and configure all application and monitoring services. Initial service provisioning is performed manually.

---

## Technology Stack

| Category | Technologies |
|---|---|
| Virtualization | Oracle VirtualBox |
| Infrastructure Management | Vagrant |
| Operating Systems | Ubuntu 22.04, CentOS Stream 9 |
| Web Server | Nginx |
| Application Server | Apache Tomcat 9 |
| Application Runtime | Java 17 |
| Build Tool | Apache Maven |
| CI/CD | Jenkins |
| Build Agent | Windows Jenkins Agent |
| Artifact | Java WAR |
| Deployment | SSH, SCP, Bash |
| Messaging | RabbitMQ |
| Caching | Memcached |
| Monitoring | Nagios Core 4.5.14 |
| Remote Monitoring | NRPE |
| Version Control | Git, GitHub |

---

## CI/CD Pipeline

Jenkins is used to automate the application build and deployment workflow.

### Jenkins Architecture

- **Jenkins Controller:** Hosted on `monitor01`.
- **Build Agent:** Windows-based inbound agent.
- **Agent Label:** `windows-build-agent`.
- **Pipeline Definition:** `jenkins/Jenkinsfile`.
- **Source Control:** GitHub.
- **Deployment Target:** `app01`.

The Jenkins controller orchestrates the pipeline, while the Windows agent executes the pipeline stages.

### Pipeline Workflow

```mermaid
flowchart TD
    A["GitHub Repository"] --> B["Jenkins Pipeline"]
    B --> C["Windows Build Agent"]
    C --> D["Maven Build"]
    D --> E["Package WAR Artifact"]
    E --> F["Archive Artifact"]
    F --> G["Transfer WAR using SCP"]
    G --> H["Execute Deployment Script over SSH"]
    H --> I["Deploy to Tomcat on app01"]
    I --> J["HTTP Health Check"]
    J --> K["Pipeline Result"]
```

### Pipeline Stages

#### 1. Build and Unit Tests

The pipeline executes:

```bash
mvn -B clean package
```

This runs the Maven package lifecycle, including the configured test phase unless tests are explicitly skipped by the project configuration.

#### 2. Archive WAR Artifact

The generated WAR artifact is archived in Jenkins:

```text
application/target/*.war
```

Artifact fingerprinting is enabled.

#### 3. Deploy to app01

The pipeline:

1. Retrieves the dedicated SSH private key from Jenkins Credentials.
2. Applies Windows file permissions to the temporary credential file.
3. Transfers the generated WAR file to `app01` using SCP.
4. Transfers the deployment script.
5. Executes the deployment script remotely through SSH.

The current deployment connection uses:

```text
Host: 127.0.0.1
Port: 2200
Username: vagrant
```

The host port `2200` is forwarded to SSH port `22` on `app01`.

### Jenkins Pipeline Configuration

```text
jenkins/
├── Jenkinsfile
└── deploy-to-app01.sh
```

The pipeline is configured to use the Jenkins credential ID:

```text
app01-deploy-key
```

The private key itself is stored outside the Git repository.

---

## Deployment Strategy

Application deployment is handled by:

```text
jenkins/deploy-to-app01.sh
```

The script performs a controlled replacement of the deployed WAR file.

### Deployment Process

1. Validate the staged WAR artifact.
2. Check that the existing application WAR is present.
3. Acquire a deployment lock to prevent concurrent deployments.
4. Stop the Tomcat service.
5. Back up the existing `ROOT.war`.
6. Back up the existing exploded `ROOT` application directory, if present.
7. Install the new WAR with the expected Tomcat ownership and permissions.
8. Start Tomcat.
9. Perform a local HTTP health check.
10. Mark the deployment successful if the health check passes.

### Deployment Paths

| Item | Path |
|---|---|
| Staged WAR | `/tmp/vprofile-v2.war` |
| Tomcat Web Applications | `/usr/local/tomcat/webapps` |
| Deployed WAR | `/usr/local/tomcat/webapps/ROOT.war` |
| Backup Directory | `/opt/vprofile-backups` |
| Deployment Script | `/tmp/deploy-to-app01.sh` |

### Health Check

The deployment script checks the application locally:

```bash
curl -sS -o /dev/null -w "%{http_code}" http://localhost:8080/
```

The deployment is considered successful when Tomcat is active and the HTTP response is either:

- `200 OK`
- `302 Found`

A `302` response can be expected when the application redirects an unauthenticated request to its login page.

### Backup and Rollback

Before replacing the application, the script creates timestamped backups of the existing WAR and, when present, the exploded application directory.

If a deployment error is detected after the rollback protection is enabled, the script attempts to:

- Stop Tomcat.
- Restore the previous WAR file.
- Restore the previous exploded application directory when available.
- Reset the Tomcat failed state.
- Restart Tomcat when a previous WAR is available.

**Operational note:** Rollback is an attempted recovery mechanism, not a guarantee of recovery in every failure scenario. The health check is a local HTTP availability check, not a complete end-to-end application test. Deployment involves stopping and restarting Tomcat, so it is not a zero-downtime deployment strategy.

---

## Infrastructure Monitoring

Nagios Core 4.5.14 is installed on `monitor01` to monitor the infrastructure and selected service endpoints.

### Monitoring Server

| Property | Value |
|---|---|
| Hostname | `monitor01` |
| IP Address | `192.168.56.16` |
| Operating System | Ubuntu 22.04 LTS |
| Monitoring Platform | Nagios Core 4.5.14 |
| Dashboard | `http://192.168.56.16/nagios` |

### Monitored Hosts

| Host | IP Address | Role |
|---|---|---|
| web01 | `192.168.56.11` | Nginx Web Server |
| app01 | `192.168.56.12` | Tomcat Application Server |
| rmq01 | `192.168.56.13` | RabbitMQ |
| mc01 | `192.168.56.14` | Memcached |
| db01 | `192.168.56.15` | Database Server |
| localhost | `127.0.0.1` | Monitoring Server |

### Service Checks

| Host | Service | Check Type |
|---|---|---|
| web01 | Nginx HTTP | HTTP |
| app01 | Tomcat | HTTP, port 8080 |
| rmq01 | RabbitMQ | TCP, port 5672 |
| mc01 | Memcached | TCP, port 11211 |
| db01 | Database | TCP, port 3306 |
| web01 | CPU Load | NRPE |
| web01 | Memory Usage | NRPE |
| web01 | Root Disk Usage | NRPE |
| app01 | CPU Load | NRPE |
| app01 | Memory Usage | NRPE |
| app01 | Root Disk Usage | NRPE |

### NRPE Monitoring

NRPE agents are configured on:

- `web01`
- `app01`

The monitoring server communicates with these agents over TCP port:

```text
5666
```

A custom script named `check_memory.sh` is used for memory monitoring.

#### Memory Thresholds

| Status | Memory Usage |
|---|---|
| OK | Below 80% |
| WARNING | 80% to below 90% |
| CRITICAL | 90% or higher |

### Monitoring Screenshots

The monitoring directory contains screenshots demonstrating the Nagios dashboard and monitoring details.

**Nagios Dashboard**

![Nagios Dashboard](monitoring/screenshots/nagios-dashboard.png)

**Nagios Monitoring Details**

![Nagios Monitoring Details](monitoring/screenshots/nagios-monitoring-details.png)

---

## Repository Structure

```text
vprofile-devops-platform/
│
├── application/
│   ├── pom.xml
│   └── src/
│
├── infrastructure/
│   ├── README.md
│   └── vagrant/
│       └── Manual_provisioning_WinMacIntel/
│           ├── Vagrantfile
│           └── .gitignore
│
├── jenkins/
│   ├── Jenkinsfile
│   └── deploy-to-app01.sh
│
├── monitoring/
│   ├── README.md
│   └── screenshots/
│       ├── nagios-dashboard.png
│       └── nagios-monitoring-details.png
│
└── .gitignore
```

Generated build artifacts, local Vagrant state, and sensitive credentials are excluded from version control.

---

## Prerequisites

Before setting up the environment, ensure that the following tools are available:

- Windows host machine.
- Oracle VirtualBox.
- Vagrant.
- Git.
- Vagrant Hostmanager plugin.
- Sufficient available memory for the configured virtual machines.
- A GitHub account and access to the project repository.

The project uses approximately 9 GB of configured virtual machine memory, in addition to the memory required by the host operating system and other running applications.

### Install the Vagrant Hostmanager Plugin

```bash
vagrant plugin install vagrant-hostmanager
```

The Vagrantfile uses Hostmanager to manage hostnames.

---

## Getting Started

### 1. Clone the Repository

```bash
git clone https://github.com/doharabi3/vprofile-devops-platform.git
```

### 2. Navigate to the Vagrant Directory

```bash
cd vprofile-devops-platform/infrastructure/vagrant/Manual_provisioning_WinMacIntel
```

### 3. Check Vagrant Status

```bash
vagrant status
```

### 4. Start the Virtual Machines

```bash
vagrant up
```

### 5. Verify the Virtual Machines

```bash
vagrant status
```

### 6. Connect to a Virtual Machine

For example:

```bash
vagrant ssh app01
```

Other useful commands:

```bash
vagrant halt
vagrant resume
vagrant reload app01
vagrant destroy
```

> **Important:** `vagrant up` creates and starts the virtual machines. It does not perform the complete manual installation and configuration of the application, database, messaging, caching, Jenkins, or Nagios services. Follow the relevant service configuration steps to reproduce the fully configured environment.

---

## Access Points

| Service | URL / Address |
|---|---|
| VProfile Application on app01 | `http://192.168.56.12:8080/` |
| Nginx Web Server | `http://192.168.56.11/` |
| Jenkins Dashboard | `http://192.168.56.16:8080/` |
| Nagios Dashboard | `http://192.168.56.16/nagios` |

The application may redirect unauthenticated users to its login page.

---

## Security Considerations

The project applies several basic security practices:

- Dedicated SSH key for Jenkins deployment.
- Jenkins Credentials for private-key management.
- Strict SSH host-key checking during deployment.
- SSH identity selection using `IdentitiesOnly=yes`.
- Sensitive credentials and private keys excluded from Git.
- Restricted permissions on the temporary SSH private-key file.
- Deployment locking to prevent concurrent deployment execution.
- Backups of the previous application deployment.

The current environment is intended as a hands-on on-premises lab. Further hardening is required before adapting it to production workloads.

---

## Current Implementation and Future Improvements

### Implemented

- [x] Six-VM infrastructure defined using Vagrant.
- [x] VirtualBox-based virtualization.
- [x] Private networking and hostname management configuration.
- [x] Manual service provisioning.
- [x] Jenkins Controller hosted on `monitor01`.
- [x] Windows Jenkins build agent.
- [x] Maven application build and WAR packaging.
- [x] Jenkins artifact archiving and fingerprinting.
- [x] SSH/SCP-based deployment to `app01`.
- [x] Deployment backup and rollback attempt.
- [x] Local HTTP deployment health check.
- [x] Nagios Core infrastructure monitoring.
- [x] NRPE-based CPU, memory, and disk monitoring on selected hosts.

### Planned Improvements

- [ ] Automate infrastructure configuration using Ansible.
- [ ] Introduce automated service provisioning.
- [ ] Add more comprehensive application health checks.
- [ ] Improve deployment verification and rollback validation.
- [ ] Introduce a zero-downtime deployment strategy.
- [ ] Expand monitoring coverage and alert notifications.
- [ ] Evaluate Zabbix as a future monitoring enhancement.
- [ ] Improve infrastructure and application security hardening.

---

## Project Status

This repository represents an evolving on-premises DevOps implementation.

The current scope covers Vagrant-based infrastructure management, a Jenkins CI/CD workflow, automated WAR deployment, and Nagios monitoring. Configuration management and further infrastructure automation are planned for subsequent project phases.
