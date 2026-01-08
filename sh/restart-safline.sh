#!/bin/bash
#用于定期重启雷池waf

#envs
#路径
scrept_path=$(readlink -f "$0")
# 定义要检查的任务
TASK="0 2 */3 * * $scrept_path"

# 检查任务是否已存在
if crontab -l 2>/dev/null | grep -Fxq "$TASK" 2>/dev/null; then
    echo "任务已存在于crontab中"
else
    # 添加任务到crontab
    (crontab -l 2>/dev/null; echo "$TASK") | crontab - 2>/dev/null
    
    # 验证是否添加成功
    if crontab -l 2>/dev/null | grep -Fxq "$TASK" 2>/dev/null; then
        echo "任务已成功添加到crontab"
        echo "当前crontab内容："
        crontab -l
    else
        echo "错误：添加任务失败"
        exit 1
    fi
fi

#envs
# 查找名为safeline-luigi的容器ID
container_id=$(docker ps --filter "name=safeline-luigi" --format "{{.ID}}")

# 检查是否找到容器
if [ -z "$container_id" ]; then
    echo "错误: 未找到名为safeline-luigi的容器"
    exit 1
fi

# 检查容器的Compose标签
compose_info=$(docker inspect "$container_id" | grep -E "com.docker.compose.(project.working_dir|project.config_files)")

# 提取工作目录和配置文件路径
saflinebase=$(echo "$compose_info" | grep "config_files" | cut -d'"' -f4)

compose_command="docker-compose -f $saflinebase"

#停止容器
$compose_command down

#启动容器
$compose_command up -d --remove-orphans