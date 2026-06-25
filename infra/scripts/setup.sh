#!/bin/bash
# infra/scripts/setup.sh
# Run once on a fresh VPS to install all dependencies

set -e
echo "🤖 Harry Setup Script"
echo "────────────────────────────────"

# Update system
sudo apt-get update && sudo apt-get upgrade -y

# Install Docker
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker $USER
sudo systemctl enable docker

# Install Docker Compose plugin
sudo apt-get install -y docker-compose-plugin

# Install Ollama
curl -fsSL https://ollama.ai/install.sh | sh
sudo systemctl enable ollama

# Pull required models
echo "📥 Pulling Ollama models (this takes a while)..."
ollama pull qwen2.5:7b
ollama pull deepseek-r1:7b
ollama pull nomic-embed-text

# Install Certbot for SSL
sudo apt-get install -y certbot

# Setup app directory
sudo mkdir -p /opt/harry
sudo chown $USER:$USER /opt/harry

# Clone repo (replace with your repo URL)
# git clone https://github.com/yourusername/harry /opt/harry

echo ""
echo "✅ Base setup complete!"
echo ""
echo "Next steps:"
echo "  1. cd /opt/harry"
echo "  2. cp .env.example .env && nano .env  # Fill in your values"
echo "  3. sudo certbot certonly --standalone -d yourdomain.com"
echo "  4. docker compose -f infra/docker-compose.prod.yml up -d"
echo "  5. Run Supabase migrations in your Supabase dashboard"