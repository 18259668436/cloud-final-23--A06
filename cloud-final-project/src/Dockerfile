# 多阶段构建Dockerfile
# 阶段1: 构建环境
# ============================================
FROM python:3.9-slim AS builder

# 设置环境变量
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

# 安装编译依赖
RUN apt-get update && apt-get install -y --no-install-recommends \
    gcc \
    g++ \
    libc-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# 复制依赖文件
COPY requirements.txt .

# 安装依赖到用户目录
RUN pip install --user --no-cache-dir -r requirements.txt -i https://mirrors.aliyun.com/pypi/simple/ --trusted-host mirrors.aliyun.com

# 阶段2: 运行环境（最小化镜像）
FROM python:3.9-alpine AS runtime

# 设置环境变量
ENV FLASK_APP=app.py \
    FLASK_ENV=production \
    PORT=5000 \
    PYTHONPATH=/app

# 创建非root用户
RUN addgroup -S appgroup && adduser -S appuser -G appgroup

WORKDIR /app

# 把依赖复制到普通用户目录（而非root），解决权限问题
COPY --from=builder /root/.local /home/appuser/.local

# 复制应用代码
COPY app/ ./app/

# 配置普通用户的PATH，让Flask能被找到
ENV PATH=/home/appuser/.local/bin:$PATH

# 修改文件权限（给普通用户依赖目录权限）
RUN chown -R appuser:appgroup /app /home/appuser/.local

# 切换到非root用户
USER appuser

# 暴露端口
EXPOSE 5000

# 健康检查用python3，且适配普通用户路径
HEALTHCHECK --interval=30s --timeout=3s --start-period=10s --retries=3 \
    CMD python3 -c "import urllib.request; urllib.request.urlopen('http://localhost:5000/health')" || exit 1

# 用python3 + 加--host=0.0.0.0
CMD ["python3", "app/app.py", "--host=0.0.0.0", "--port=5000"]
