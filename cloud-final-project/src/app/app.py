#!/usr/bin/env python3
"""Flask应用,用于演示Docker容器化部署"""
import os
import socket
import json
from datetime import datetime
from flask import Flask, jsonify, request

app = Flask(__name__)

# 全局变量用于跟踪请求
request_count = 0

@app.before_request
def before_request():
    """记录请求计数"""
    global request_count
    request_count += 1

@app.route('/')
def index():
    """主页"""
    return jsonify({
        'project': 'Cloud Computing Final Project',
        'version': '1.0.0',
        'hostname': socket.gethostname(),
        'timestamp': datetime.now().isoformat(),
        'request_count': request_count,
        'message': 'Welcome to Docker Containerization Demo'
    })

@app.route('/health')
def health():
    """健康检查端点"""
    return jsonify({
        'status': 'healthy',
        'timestamp': datetime.now().isoformat(),
        'service': 'flask-app'
    }), 200

@app.route('/env')
def show_env():
    """显示环境变量"""
    env_vars = {
        'flask_env': os.getenv('FLASK_ENV', 'development'),
        'port': os.getenv('PORT', '5000'),
        'hostname': socket.gethostname(),
        'python_version': os.sys.version,
        'container_id': socket.gethostname()
    }
    return jsonify(env_vars)

@app.route('/info')
def info():
    """系统信息"""
    return jsonify({
        'os': os.name,
        'platform': os.sys.platform,
        'working_dir': os.getcwd(),
        'cpu_count': os.cpu_count(),
        'user': os.getenv('USER', 'unknown')
    })

@app.route('/echo', methods=['POST'])
def echo():
    """回显请求数据"""
    data = request.get_json() or request.form.to_dict()
    return jsonify({
        'received': data,
        'timestamp': datetime.now().isoformat(),
        'headers': dict(request.headers)
    })

@app.route('/version')
def version():
    """版本信息"""
    return jsonify({
        'app_version': '1.0.0',
        'api_version': 'v1',
        'docker_support': True,
        'multi_stage_build': True
    })

if __name__ == '__main__':
    import argparse
    parser = argparse.ArgumentParser(description='Flask Docker Demo')
    parser.add_argument('--host', default='0.0.0.0', help='Host to bind')
    parser.add_argument('--port', type=int, default=5000, help='Port to bind')
    parser.add_argument('--debug', action='store_true', help='Debug mode')
    
    args = parser.parse_args()
    
    print(f"Starting Flask app on {args.host}:{args.port}")
    print(f"Environment: {os.getenv('FLASK_ENV', 'development')}")
    print(f"Python: {os.sys.version}")
    
    app.run(host=args.host, port=args.port, debug=args.debug)
