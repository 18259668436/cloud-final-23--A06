#!/bin/bash
# run.sh - Docker容器运行演示脚本
set -euo pipefail

# 颜色定义（优化输出可读性）
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # 重置颜色

echo -e "${YELLOW}=== Docker容器运行演示 ===${NC}"
echo ""

# 定义容器/端口常量
CONTAINER1="cloud-final-demo1"
PORT1="8081:5000"
CONTAINER2="cloud-final-demo2"
PORT2="8082:5000"
CONTAINER3="cloud-final-demo3"
PORT3="8083:5000"
IMAGE="cloud-final-demo:latest"

# 1. 清理旧容器
echo "[1/6] 清理旧容器..."
docker stop $CONTAINER1 $CONTAINER2 $CONTAINER3 2>/dev/null || true
docker rm $CONTAINER1 $CONTAINER2 $CONTAINER3 2>/dev/null || true
echo "$CONTAINER1"
echo "$CONTAINER2"
echo "$CONTAINER3"

# 2. 演示1：基础运行
echo -e "\n[2/6] 演示1：基础运行（端口映射）"
echo "容器: $CONTAINER1"
echo "端口: $PORT1"
docker run -d --name $CONTAINER1 --pull=never -p $PORT1 $IMAGE
sleep 2

# 3. 演示2：环境变量配置
echo -e "\n[3/6] 演示2：环境变量配置"
echo "容器: $CONTAINER2"
echo "端口: $PORT2"
docker run -d --name $CONTAINER2 --pull=never -p $PORT2 -e FLASK_ENV=development $IMAGE
sleep 2

# 4. 演示3：卷挂载演示
echo -e "\n[4/6] 演示3：卷挂载演示"
echo "容器: $CONTAINER3"
echo "端口: $PORT3"
mkdir -p ../data/{logs,config} || true
echo "测试数据" > ../data/config/test.txt || true
docker run -d --name $CONTAINER3 --pull=never -p $PORT3 \
  -v "$(pwd)/../data/logs:/app/logs" \
  -v "$(pwd)/../data/config:/app/config:ro" \
  $IMAGE
sleep 2

# 5. 容器运行状态
echo -e "\n[5/6] 容器运行状态:"
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | grep -E "NAMES|cloud-final-demo"

# 6. 健康检查（核心修复：增加全局延迟，兼容所有容器初始化）
echo -e "\n[6/6] 健康检查:"
sleep 8  # 给所有容器足够时间完成健康检查初始化
for PORT in 8081 8082 8083; do
  # 重试3次健康检查，避免网络抖动
  for i in {1..3}; do
    response=$(curl -s --max-time 3 http://localhost:$PORT/health)
    if echo "$response" | grep -qi "healthy"; then
      echo -e "端口 $PORT: ${GREEN}✓ 正常${NC}"
      break
    fi
    sleep 1
  done
  if ! echo "$response" | grep -qi "healthy"; then
    echo -e "端口 $PORT: ${RED}✗ 异常${NC}"
    echo "  └─ 容器日志（前5行）:"
    docker logs "cloud-final-demo${PORT: -1}" | head -5
  fi
done

# 最终提示
echo -e "\n${GREEN}✅ 演示启动完成!${NC}\n"
echo -e "📌 访问地址:"
echo "  http://localhost:8081  - 基础运行"
echo "  http://localhost:8082  - 环境变量"
echo "  http://localhost:8083  - 卷挂载"
echo -e "\n🔧 测试命令:"
echo "  curl http://localhost:8081/health"
echo "  curl http://localhost:8082/env"
echo "  curl http://localhost:8083/info"
