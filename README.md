![Bash](https://img.shields.io/badge/Shell-Bash-4EAA25)
![Linux](https://img.shields.io/badge/Linux-FCC624?logo=linux&logoColor=black)
![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)
# Server Health Check


A Bash automation script designed to monitor the health of multiple remote Linux servers through SSH.

## Features

- Monitor system uptime.
- Check disk usage.
- Monitor memory usage.
- Count failed SSH login attempts when authentication logs are available.
- Support monitoring multiple servers.
- Generate timestamped log files.
- Handle SSH connection failures.
- Validate user inputs and configuration.

## Requirements

- Linux operating system.
- Bash 4.0 or later.
- OpenSSH client.
- SSH key-based authentication configured.
- Remote Linux servers with required system utilities.

## Project Structure

```text
server-health-check/
│
├── server_health_check.sh
└── README.md
