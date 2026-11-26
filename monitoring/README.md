\# Infrastructure Monitoring with Nagios



\## Overview



Nagios Core 4.5.14 is deployed on the monitoring server to monitor the health and availability of the VProfile on-premises infrastructure.



\*\*Monitoring Server\*\*

\- Hostname: `monitor01`

\- IP Address: `192.168.56.16`

\- Operating System: Ubuntu 22.04 LTS

\- Dashboard: `http://192.168.56.16/nagios`



\## Monitored Infrastructure



| Host | IP Address | Monitoring Role |

|---|---|---|

| web01 | 192.168.56.11 | Nginx Web Server |

| app01 | 192.168.56.12 | Tomcat Application Server |

| rmq01 | 192.168.56.13 | RabbitMQ |

| mc01 | 192.168.56.14 | Memcached |

| db01 | 192.168.56.15 | Database Server |

| localhost | 127.0.0.1 | Monitoring Server |



\## Service Monitoring



| Host | Service | Check Type |

|---|---|---|

| web01 | Nginx HTTP | HTTP |

| app01 | Tomcat | HTTP (8080) |

| rmq01 | RabbitMQ | TCP (5672) |

| mc01 | Memcached | TCP (11211) |

| db01 | Database | TCP (3306) |

| web01 | CPU Load | NRPE |

| web01 | Memory Usage | NRPE |

| web01 | Root Disk Usage | NRPE |

| app01 | CPU Load | NRPE |

| app01 | Memory Usage | NRPE |

| app01 | Root Disk Usage | NRPE |



\## NRPE Monitoring



NRPE is configured on:

\- web01

\- app01



The monitoring server communicates with the remote NRPE agents over TCP port `5666`.



Custom memory monitoring script: `check\_memory.sh`.



Memory check thresholds:

\- OK: Below 80%

\- WARNING: 80% to below 90%

\- CRITICAL: 90% or higher



\## Monitoring Capabilities



\- Host availability monitoring

\- HTTP service monitoring

\- TCP port availability checks

\- CPU load monitoring

\- Memory utilization monitoring

\- Root filesystem utilization monitoring

\- Centralized infrastructure visibility through Nagios



\## Validation



Nagios configuration was validated before reloading the service.



The monitoring dashboard is accessible at:



`http://192.168.56.16/nagios`



\## Future Improvements



\- Add monitoring for additional infrastructure components.

\- Expand custom monitoring scripts.

\- Integrate Zabbix as a future monitoring enhancement.

\- Improve alerting and notification coverage.


## Monitoring Screenshots

The following screenshots demonstrate the Nagios monitoring dashboard and monitored infrastructure.

### Nagios Dashboard

![Nagios Dashboard](screenshots/nagios-dashboard.png)

### Nagios Monitoring Details

![Nagios Monitoring Details](screenshots/nagios-monitoring-details.png)

