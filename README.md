# Create a .env file
# .env.example
AZP_ORG=your-org
AZP_POOL=Default
AZP_AGENT_NAME=azp-agent
AZP_TOKEN=your-pat-here

# Start 3 agents:
docker compose up -d --build --scale devops-agent=3