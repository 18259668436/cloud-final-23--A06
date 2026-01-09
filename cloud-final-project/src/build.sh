#!/bin/bash
# build.sh - Docker镜像构建脚本

set -e  # 出错即停止

# 禁用 buildx，使用传统构建
export DOCKER_BUILDKIT=0

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 占位容器名称（用于锁定base镜像，避免被K8s GC清理）
HOLD_CONTAINER="hold-cloud-final-demo-base"

echo -e "${BLUE}=== Docker镜像构建开始 ===${NC}"
echo -e "时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo -e "目录: $(pwd)"
echo ""

# 1. 构建基础镜像（未优化）
echo -e "${YELLOW}[1/4] 构建基础镜像（未优化）...${NC}"
docker build --network=host -t cloud-final-demo:base -f Dockerfile.base .

# 关键：创建占位容器，锁定base镜像（避免被K8s GC清理）
if docker ps -a --filter "name=${HOLD_CONTAINER}" | grep -q "${HOLD_CONTAINER}"; then
    docker rm -f "${HOLD_CONTAINER}" >/dev/null 2>&1  # 删除旧的占位容器
fi
docker run -d --name "${HOLD_CONTAINER}" --network=none cloud-final-demo:base sleep infinity >/dev/null 2>&1
echo -e "${GREEN}✓ 创建占位容器 ${HOLD_CONTAINER}，保护base镜像不被清理${NC}"

# 2. 构建多阶段镜像（优化）
echo -e "${YELLOW}[2/4] 构建多阶段镜像（优化）...${NC}"
docker build --network=host -t cloud-final-demo:1.0.0 -f Dockerfile .

# 3. 打标签
echo -e "${YELLOW}[3/4] 打标签...${NC}"
docker tag cloud-final-demo:1.0.0 cloud-final-demo:latest
# 给 latest 镜像创建占位容器，避免被GC清理
HOLD_CONTAINER_LATEST="hold-cloud-final-demo-latest"
if docker ps -a --filter "name=${HOLD_CONTAINER_LATEST}" | grep -q "${HOLD_CONTAINER_LATEST}"; then
    docker rm -f "${HOLD_CONTAINER_LATEST}" >/dev/null 2>&1
fi
docker run -d --name "${HOLD_CONTAINER_LATEST}" --network=none cloud-final-demo:latest sleep infinity >/dev/null 2>&1
echo -e "${GREEN}✓ 创建占位容器 ${HOLD_CONTAINER_LATEST}，保护latest镜像不被清理${NC}"
echo -e "${GREEN}✓ 创建标签: latest${NC}"

# 4. 显示所有镜像大小对比（确保base/1.0.0/latest都输出）
echo -e "${YELLOW}[4/4] 镜像大小对比:${NC}"
echo "┌─────────────────────┬──────────────┐"
echo "│ 镜像标签            │ 大小         │"
echo "├─────────────────────┼──────────────┤"
# 遍历三个标签，强制输出（即使获取失败也标注）
for tag in base 1.0.0 latest; do
    # 获取镜像大小，失败则显示"获取失败"
    size=$(docker images "cloud-final-demo:${tag}" --format "{{.Size}}" 2>/dev/null || echo "获取失败")
    # 对齐格式（base/1.0.0占8字符，latest占6字符，补制表符）
    if [ "$tag" = "latest" ]; then
        echo "│ ${tag}\t\t│ ${size} │"
    else
        echo "│ ${tag}\t\t│ ${size} │"
    fi
done
echo "└─────────────────────┴──────────────┘"

# 5. 计算瘦身效果
echo -e "\n镜像瘦身效果对比:"
echo "-------------------------------------"
base_size=$(docker images cloud-final-demo:base --format "{{.Size}}" 2>/dev/null || echo "获取失败")
opt_size=$(docker images cloud-final-demo:1.0.0 --format "{{.Size}}" 2>/dev/null || echo "获取失败")
echo "  base（未优化）: ${base_size}"
echo "  1.0.0（优化）: ${opt_size}"
echo "  latest（优化）: ${opt_size}"

# 最终输出所有镜像
echo -e "\n${GREEN}✅ 镜像构建完成!${NC}"
echo -e "\n📋 完整可用镜像列表:"
docker images | grep cloud-final-demo

# 提示：如何清理占位容器
echo -e "\n${YELLOW}💡 若需删除base镜像，先执行：docker rm -f ${HOLD_CONTAINER} && docker rmi cloud-final-demo:base${NC}"
