#!/bin/bash
# test.sh - 功能验证脚本
set -uo pipefail

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}项目功能验证测试${NC}"
echo "================================="

# 初始化变量
PASS=0
FAIL=0
CONTAINER_ID="unknown"
TEST_CONTAINER="test-container"
TEST_PORT="9999:5000"
health_ok=0
home_ok=0
env_ok=0

# 1. 自动识别镜像名
echo -e "\n1. 检查镜像..."
IMAGE=$(docker images --format "{{.Repository}}:{{.Tag}}" | grep -E "cloud-final-demo" | head -1)
if [ -n "$IMAGE" ]; then
    echo -e "   ${GREEN}✓ 镜像存在（自动识别：$IMAGE）${NC}"
    ((PASS++))
else
    echo -e "   ${RED}✗ 未找到cloud-final-demo相关镜像${NC}"
    echo "   本地镜像列表："
    docker images --format "{{.Repository}}:{{.Tag}}" | grep -E "demo|cloud" || echo "   无相关镜像"
    ((FAIL++))
    exit 1
fi

# 2. 启动测试容器
echo -e "\n2. 启动测试容器..."
docker rm -f "$TEST_CONTAINER" 2>/dev/null || true
CONTAINER_ID=$(docker run -d --name "$TEST_CONTAINER" -p "$TEST_PORT" "$IMAGE" 2>/dev/null || echo "启动失败")
if [ "$CONTAINER_ID" != "启动失败" ]; then
    echo "   容器ID: $CONTAINER_ID"
    ((PASS++))
else
    echo -e "   ${RED}✗ 容器启动失败${NC}"
    echo "   错误原因：$(docker run --rm -p "$TEST_PORT" "$IMAGE" 2>&1 | head -2)"
    ((FAIL++))
    exit 1
fi

# 等待初始化
echo -e "   ${YELLOW}等待10秒，让容器初始化...${NC}"
sleep 10

# 3. 测试健康检查（重试）
echo -e "\n3. 测试健康检查..."
response=""
for i in {1..3}; do
    response=$(curl -s --max-time 5 "http://localhost:${TEST_PORT%:*}/health")
    echo "$response" | grep -qi "healthy" && break
    sleep 1
done
if echo "$response" | grep -qi "healthy"; then
    echo -e "   ${GREEN}✓ 健康检查通过${NC}"
    ((PASS++))
    health_ok=1
else
    echo -e "   ${RED}✗ 健康检查失败${NC}"
    echo "   响应: $response"
    ((FAIL++))
fi

# 4. 测试主页
echo -e "\n4. 测试主页..."
response=$(curl -s --max-time 5 "http://localhost:${TEST_PORT%:*}/")
if [ -n "$response" ] && ! echo "$response" | grep -qi "404" && ! echo "$response" | grep -qi "500"; then
    echo -e "   ${GREEN}✓ 主页访问通过${NC}"
    ((PASS++))
    home_ok=1
else
    echo -e "   ${RED}✗ 主页访问失败${NC}"
    echo "   响应: $response"
    ((FAIL++))
fi

# 5. 测试环境变量
echo -e "\n5. 测试环境变量..."
response=$(curl -s --max-time 5 "http://localhost:${TEST_PORT%:*}/env")
if [ -n "$response" ]; then
    echo "$response" | grep -qi "flask_env" && env_ok=1
    echo "$response" | grep -qi "environment" && env_ok=1
fi
if [ $env_ok -eq 1 ]; then
    echo -e "   ${GREEN}✓ 环境变量功能正常${NC}"
    ((PASS++))
else
    echo -e "   ${YELLOW}⚠ 环境变量接口未实现（非致命）${NC}"
    echo "   响应: $response"
fi

# 6. 生成测试报告（先报告，后清理）
echo -e "\n📊 测试报告"
echo "=========="
echo "镜像检查: $(if (( PASS >=1 )); then echo -e "${GREEN}✓${NC}"; else echo -e "${RED}✗${NC}"; fi)"
echo "容器启动: $(if [ "$CONTAINER_ID" != "启动失败" ]; then echo -e "${GREEN}✓${NC}"; else echo -e "${RED}✗${NC}"; fi)"
echo "健康检查: $(if [ $health_ok -eq 1 ]; then echo -e "${GREEN}✓${NC}"; else echo -e "${RED}✗${NC}"; fi)"
echo "主页访问: $(if [ $home_ok -eq 1 ]; then echo -e "${GREEN}✓${NC}"; else echo -e "${RED}✗${NC}"; fi)"
echo "环境变量: $(if [ $env_ok -eq 1 ]; then echo -e "${GREEN}✓${NC}"; else echo -e "${YELLOW}⚠ 未实现${NC}"; fi)"
echo ""

# 7. 清理容器（移到报告后）
echo -e "6. 清理测试容器..."
docker stop "$TEST_CONTAINER" 2>/dev/null || true
docker rm "$TEST_CONTAINER" 2>/dev/null || true
echo -e "   ${GREEN}✓ 容器已清理${NC}"

# 最终结果
if (( FAIL == 0 )); then
    echo -e "\n${GREEN}✅ 核心功能测试通过！${NC}"
    exit 0
else
    echo -e "\n${RED}❌ 有 $FAIL 项核心测试失败，请检查！${NC}"
    exit 1
fi
