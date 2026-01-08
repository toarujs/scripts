#!/bin/bash

#envs
app_name="nacos"   #app名称



#一般情况无需改动
backup_path="/backup/$app_name"
datetime=$(date "+%Y%m%d%H%M%S")
backup_mulu="$backup_path/$datetime"
#路径
scrept_path=$(readlink -f "$0")
#自定义
app_path="/docker-image"  #app目录
CUTOFF_TIME=$(date -d "-24 hours" "+%Y%m%d%H%M%S")   #保存时长

# 定义要检查的任务
#使用时记得确定时间是否正确
TASK="*/10 * * * * $scrept_path"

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

#查找并创建备份文件夹
if [ -d "$backup_mulu" ]; then
mkdir -p "$backup_mulu"
else
rm -rf "$backup_mulu"
mkdir -p "$backup_mulu"
fi

if [ -d $app_path ]; then
    #备份文件
    docker cp nacos-standalone-derby:/home/nacos/conf "$backup_mulu/conf"
    docker cp nacos-standalone-derby:/home/nacos/data "$backup_mulu/data"
    docker cp nacos-standalone-derby:/home/nacos/logs "$backup_mulu/logs"
else
    # 检测到无文件，app工作异常
    echo "文件不存在"
    echo "$app_name 存在异常" >> /backup/backup_log/log.txt
fi
    # 查找并删除过期文件
echo "当前时间: $(date '+%Y%m%d%H%M%S')"
echo "删除截止时间: $CUTOFF_TIME"
echo "目标目录: $$backup_path"
echo ""

# 列出要删除的文件夹
echo "将要删除的文件夹:"
find "$$backup_path" -maxdepth 1 -type d -name "[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]" | \
while read -r folder; do
    folder_name=$(basename "$folder")
    if [[ "$folder_name" < "$CUTOFF_TIME" ]]; then
        echo "删除: $folder_name"
        # 取消下面的注释以实际删除
        rm -rf "$folder"
    fi
done
