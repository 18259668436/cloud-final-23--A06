#!/bin/bash
# 一键启动云计算项目

echo "云计算项目 - 一键启动"
echo "============================"

echo "步骤1: 环境准备"
./setup-env.sh

echo -e "\n步骤2: 构建Docker镜像"
cd src
./build.sh

echo -e "\n步骤3: 启动演示"
./run.sh

echo -e "\n步骤4: 运行测试"
./test.sh

echo -e "\n✅ 所有步骤完成!"
echo -e "\n项目地址:"
echo "  - 主页: http://localhost:8081"
echo "  - 环境变量: http://localhost:8082/env"
echo "  - 系统信息: http://localhost:8083/info"
echo -e "\n管理命令:"
echo "  docker ps                 # 查看容器"
echo "  docker logs <容器名>      # 查看日志"
echo "  docker exec -it <容器名> sh  # 进入容器"
