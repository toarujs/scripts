#!/bin/bash

# 获取所有 screen 会话列表
screen_list=$(screen -ls | grep -oE '[0-9]+\.[^[:space:]]+')

# 检查是否有 screen 会话
if [ -z "$screen_list" ]; then
    echo "没有找到 screen 会话。"
else
    # 遍历每个 screen 会话并删除
    for session in $screen_list; do
        screen -S "${session}" -X quit
        echo "已删除 screen 会话: $session"
    done
fi