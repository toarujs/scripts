#!/bin/bash
#safeline_backup.sh

#envs
app_path="/data/safeline"
backup_path="/backup/safeline"
datetime=$(date -d "-1 day" "+%Y%m%d")
backup_mulu="$backup_path/$datetime"


#查找并创建备份文件夹
if [ -d "$backup_mulu" ]; then
mkdir -p "$backup_mulu"
else
rm -rf "$backup_mulu"
mkdir -p "$backup_mulu"
fi

if [ -d $app_path ]; then
    #备份文件
    cp -r $app_path/logs "$backup_mulu/logs"
    cp -r $app_path/resources "$backup_mulu/resources"
else
    # 检测到无文件，nextcloud工作异常
    echo "文件不存在"
fi
    # 查找并删除过期文件
find $backup_path -mindepth 1 -maxdepth 1 -type d -mtime +30 -print0 | xargs -0 rm -rf