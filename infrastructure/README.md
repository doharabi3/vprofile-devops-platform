

\# Infrastructure Architecture



\## Project Overview



This project implements an on-premises multi-tier infrastructure environment using Vagrant and VirtualBox.



The infrastructure consists of six virtual machines connected through a private network.



\## Infrastructure Components



| VM Name | Role | Operating System | Private IP | RAM |

|---|---|---|---|---:|

| web01 | Nginx Web Server | Ubuntu 22.04 | 192.168.56.11 | 768 MB |

| app01 | Apache Tomcat Application Server | CentOS Stream 9 | 192.168.56.12 | 3072 MB |

| rmq01 | RabbitMQ Message Broker | CentOS Stream 9 | 192.168.56.13 | 1024 MB |

| mc01 | Memcached Server | CentOS Stream 9 | 192.168.56.14 | 768 MB |

| db01 | Database Server | CentOS Stream 9 | 192.168.56.15 | 1536 MB |

| monitor01 | Jenkins Controller and Nagios Monitoring | Ubuntu 22.04 | 192.168.56.16 | 2048 MB |



\## Architecture and Networking



\- Virtual machine provisioning is managed using Vagrant.

\- VirtualBox is used as the virtualization provider.

\- All VMs communicate through a private network.

\- Private network subnet: `192.168.56.0/24`.

\- Hostname management is configured through the Vagrant Hostmanager plugin.

\- VirtualBox GUI is disabled for headless operation.

\- Vagrant boot timeout is configured to 600 seconds.



\## Resource Allocation



\- Total configured VM memory: 9 GB.

\- monitor01 is configured with 2 virtual CPUs.

\- Other VM CPU allocations use VirtualBox defaults.



\## Directory Structure



```text

infrastructure/

└── vagrant/

&#x20;   └── Manual\_provisioning\_WinMacIntel/

&#x20;       ├── Vagrantfile

&#x20;       └── .gitignore

```



\## Provisioning



The environment is managed through Vagrant commands:



```bash

vagrant status

vagrant up

vagrant halt

vagrant destroy

```



Run these commands from the directory containing the Vagrantfile.



\## Note



This directory documents the manual infrastructure implementation. Automation and configuration management improvements will be added in later project phases.



