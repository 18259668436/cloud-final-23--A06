# Docker镜像版本管理规范
## 版本标签规则
- `1.0.0`: 主版本.次版本.修订版本
- `latest`: 最新稳定版（始终指向最新的`X.Y.Z`正式版本,X（主版本）、Y(次版本）、Z（修订版本））
- `base`: 未优化的基础镜像（仅安装依赖，用于多阶段构建的基础层）
- `hold-*`: 占位容器标签（用于保护镜像不被K8s GC清理，非镜像Tag）

## 构建命令示例
1. 构建基础镜像: `docker build -t cloud-final-demo:base -f Dockerfile.base .`
2. 构建优化镜像: `docker build -t cloud-final-demo:1.0.0 -f Dockerfile .`
3. 标记为最新: `docker tag cloud-final-demo:1.0.0 cloud-final-demo:latest`
4. 自动化构建（推荐）: `./build.sh`（执行构建脚本，自动完成上述所有操作+创建占位容器）

## 镜像清理
### 1. 清理所有cloud-final-demo镜像（需先删除占位容器）
# 删除占位容器
docker rm -f hold-cloud-final-demo-base hold-cloud-final-demo-latest
# 删除镜像
docker rmi $(docker images cloud-final-demo -q)
