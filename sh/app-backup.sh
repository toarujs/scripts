#!/bin/bash
#app_backup.sh

#envs
#自定义
app_path="/data"  #app目录
app_name="app"   #app名称
save_day="30"   #保存时长

#一般情况无需改动
backup_path="/backup/$app_name"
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
    cp -r $app_path/config "$backup_mulu/config"
else
    # 检测到无文件，app工作异常
    echo "文件不存在"
    echo "$app_name 存在异常" >> /backup/backup_log/log.txt
fi
    # 查找并删除过期文件
find $backup_path -mindepth 1 -maxdepth 1 -type d -mtime +$save_day -print0 | xargs -0 rm -rf
