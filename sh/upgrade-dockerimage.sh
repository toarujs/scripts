#!/bin/bash

# 定义输出文件路径
output_file="/data/update.txt"

# 确保输出目录存在
mkdir -p "$(dirname "$output_file")"

#删除未被容器使用的镜像
docker image prune -a -f

# 清空或创建输出文件
> "$output_file"

# 获取所有Docker镜像ID列表
image_ids=$(docker images -q)

# 检查是否有镜像存在
if [ -z "$image_ids" ]; then
    echo "没有找到Docker镜像。"
    exit 0
fi

# 遍历每个镜像ID
for image_id in $image_ids; do
    # 获取镜像的仓库名和标签
    image_info=$(docker inspect --format='{{.RepoTags}}' "$image_id")
    # 清理输出格式（去除括号和切片）
    image_name=$(echo "$image_info" | tr -d '[]' | cut -d ' ' -f 1)
    
    if [ -z "$image_name" ] || [ "$image_name" = "<none>" ]; then
        continue
    fi

    echo "正在更新镜像: $image_name"
    
    # 尝试拉取新镜像
    pull_output=$(docker pull "$image_name" 2>&1)
    pull_status=$?
    
    if [ $pull_status -eq 0 ]; then
        # 检查是否下载了新镜像
        if echo "$pull_output" | grep -q "Status: Downloaded newer image"; then
            echo "镜像已更新: $image_name"
            echo "$image_name" >> "$output_file"
        else
            echo "镜像已是最新: $image_name"
        fi
    else
        echo "更新失败: $image_name"
        echo "错误信息: $pull_output"
    fi
done

echo "更新完成。已更新的镜像记录在: $output_file"