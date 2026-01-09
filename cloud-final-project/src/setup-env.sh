#!/bin/bash
# setup-env.sh - 环境验证与准备脚本

echo "=== Docker环境准备 ==="

# 1. 系统信息
echo -e "\n[1/5] 检查系统信息..."
lsb_release -a 2>/dev/null || echo "未安装lsb_release"

# 2. 检查Docker安装状态
echo -e "\n[2/5] 检查Docker安装状态..."
if command -v docker &> /dev/null; then
    echo "✓ Docker已安装: $(docker --version | cut -d' ' -f3-5)"
else
    echo "Docker未安装，开始安装..."
    
    # 安装Docker（官方方法）
    echo "安装Docker依赖..."
    sudo apt update
    sudo apt install -y apt-transport-https ca-certificates curl software-properties-common
    
    echo "添加Docker官方GPG密钥..."
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo apt-key add -
    
    echo "添加Docker仓库..."
    sudo add-apt-repository "deb [arch=amd64] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable"
    
    echo "安装Docker..."
    sudo apt update
    sudo apt install -y docker-ce docker-ce-cli containerd.io
    
    echo "配置用户权限..."
    sudo usermod -aG docker $USER
    echo "⚠️  请重新登录或运行 'newgrp docker' 生效"
    
    echo "启动Docker服务..."
    sudo systemctl start docker
    sudo systemctl enable docker
    
    echo "✓ Docker安装完成"
fi

# 3. 验证Docker运行
echo -e "\n[3/5] 验证Docker运行..."
if docker run --rm hello-world 2>/dev/null | grep -q "Hello from Docker"; then
    echo "✓ Docker运行正常"
else
    echo "⚠️  Docker运行异常，尝试重启..."
    sudo systemctl restart docker
    sleep 2
    docker run --rm hello-world
fi

# 4. 创建项目目录结构
echo -e "\n[4/5] 创建项目结构..."
PROJECT_DIR="$HOME/cloud-final-project"
mkdir -p $PROJECT_DIR/{src/app,assets,report,slides,data,logs,config}
cd $PROJECT_DIR

echo "项目目录: $PROJECT_DIR"
echo "目录结构:"
tree -L 2 $PROJECT_DIR 2>/dev/null || find $PROJECT_DIR -type d | sed 's|[^/]*/|- |g'

# 5. 环境变量设置
cat > .env << 'EOF2'
# 项目环境配置
PROJECT_NAME=cloud-final-docker
APP_VERSION=1.0.0
REGISTRY_URL=registry.example.com
BUILD_DATE=$(date +%Y%m%d)
DOCKER_NETWORK=cloud-final-net
LOG_LEVEL=INFO
EOF2

echo -e "\n[5/5] 环境变量配置完成:"
cat .env

echo -e "\n环境准备完成!"
echo -e "\n后续步骤:"
echo "1. 如果是第一次使用docker,请重新登录或运行: newgrp docker"
echo "2. 进入项目目录: cd $PROJECT_DIR"

