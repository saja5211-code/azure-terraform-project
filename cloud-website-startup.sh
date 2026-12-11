#!/bin/bash
apt-get update -y
apt-get install -y docker.io

systemctl start docker
systemctl enable docker

docker pull israa58600/cloud-website:latest
docker run -d --name cloud-website-container --restart always -p 80:80 israa58600/cloud-website:latest