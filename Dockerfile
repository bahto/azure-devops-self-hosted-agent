FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TARGETARCH="linux-x64"

# Basis tools + prerequisites
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y \
      ca-certificates \
      curl \
      git \
      jq \
      libicu74 \
      apt-transport-https \
      gnupg \
      lsb-release \
      iputils-ping \ 
      procps && \
    rm -rf /var/lib/apt/lists/*

# Docker CE + buildx + compose plugin
RUN install -m 0755 -d /etc/apt/keyrings && \
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg && \
    chmod a+r /etc/apt/keyrings/docker.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu noble stable" \
      > /etc/apt/sources.list.d/docker.list && \
    apt-get update && \
    apt-get install -y \
      docker-ce \
      docker-ce-cli \
      containerd.io \
      docker-buildx-plugin \
      docker-compose-plugin && \
    rm -rf /var/lib/apt/lists/*

# Azure CLI
RUN curl -sL https://aka.ms/InstallAzureCLIDeb | bash

WORKDIR /azp/

COPY ./start.sh ./
RUN chmod +x ./start.sh

ENV AGENT_ALLOW_RUNASROOT="true"

# Zorgt dat signals correct aankomen bij start.sh (belangrijk voor cleanup trap)
ENTRYPOINT ["/bin/bash", "./start.sh"]
