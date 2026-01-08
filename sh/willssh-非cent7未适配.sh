#!/usr/bin/bash

set -e

# 判断当前用户
if [ "$(id -u)" -ne 0 ]; then
    echo "当前用户不是root用户"
    echo "如有需要，请在文件中禁用权限检查"
    echo "脚本已退出"
    exit 1
else
    echo "请确保开启密钥登陆或系统内存在其他用户，否则可能会导致无法登陆"
    read -rp "是否要继续运行脚本？请输入 y 或 yes 继续，其他输入将退出：" answer
    # 将输入转换为小写
    answer=$(echo "$answer" | tr '[:upper:]' '[:lower:]')
    if [ "$answer" != "y" ] && [ "$answer" != "yes" ]; then
        echo "你选择不继续，脚本已退出。"
        exit 1
    fi
fi

#检查系统版本


# 检查系统包管理器型号
if command -v apt-get &> /dev/null; then
    PACKAGE_MANAGER="apt"
elif command -v yum &> /dev/null; then
    PACKAGE_MANAGER="yum"
elif command -v dnf &> /dev/null; then
    PACKAGE_MANAGER="dnf"
else
    echo "未识别的包管理器，脚本退出。"
    exit 1
fi

# 根据包管理器型号检查并升级ssh版本并安装其余必要软件
if [ "$PACKAGE_MANAGER" = "apt" ]; then
    sudo apt-get update
    sudo apt-get install --only-upgrade openssh-server -y
elif [ "$PACKAGE_MANAGER" = "yum" ]; then
    sudo yum update openssh -y
elif [ "$PACKAGE_MANAGER" = "dnf" ]; then
    sudo dnf upgrade openssh -y
fi

if [ "$PACKAGE_MANAGER" = "apt" ]; then
    sudo apt-get install epel-release -y
elif [ "$PACKAGE_MANAGER" = "yum" ]; then
    sudo yum install epel-release -y
elif [ "$PACKAGE_MANAGER" = "dnf" ]; then
    sudo dnf install epel-release -y
fi

if [ "$PACKAGE_MANAGER" = "apt" ]; then
    sudo apt-get install fail2ban libpam-pwquality -y
elif [ "$PACKAGE_MANAGER" = "yum" ]; then
    sudo yum install  fail2ban pam_pwquality -y
elif [ "$PACKAGE_MANAGER" = "dnf" ]; then
    sudo dnf install fail2ban pam_pwquality -y
fi

# 查看ssh超时策略并配置10分钟超时
SSH_CONFIG="/etc/ssh/sshd_config"
# 备份原始配置文件
sudo cp $SSH_CONFIG $SSH_CONFIG.backup
# 设置超时时间
sudo sed -i 's/^#ClientAliveInterval. */ClientAliveInterval 600/' $SSH_CONFIG
sudo sed -i 's/^ClientAliveInterval.*/ClientAliveInterval 600/' $SSH_CONFIG
sudo sed -i 's/^#ClientAliveCountMax. */ClientAliveCountMax 0/' $SSH_CONFIG
sudo sed -i 's/^ClientAliveCountMax.*/ClientAliveCountMax 0/' $SSH_CONFIG
if ! grep -q "ClientAliveInterval 600" $SSH_CONFIG; then
    echo "ClientAliveInterval 600" | sudo tee -a $SSH_CONFIG
fi
if ! grep -q "ClientAliveCountMax 0" $SSH_CONFIG; then
    echo "ClientAliveCountMax 0" | sudo tee -a $SSH_CONFIG
fi

# 查看ssh是否禁用空密码登陆并配置
sudo sed -i 's/^#PermitEmptyPasswords. */PermitEmptyPasswords no/' $SSH_CONFIG
sudo sed -i 's/^PermitEmptyPasswords.*/PermitEmptyPasswords no/' $SSH_CONFIG
if ! grep -q "PermitEmptyPasswords no" $SSH_CONFIG; then
    echo "PermitEmptyPasswords no" | sudo tee -a $SSH_CONFIG
fi

# 查看是否允许root远程登陆并配置
sudo sed -i 's/^#PermitRootLogin. */PermitRootLogin no/' $SSH_CONFIG
sudo sed -i 's/^PermitRootLogin.*/PermitRootLogin no/' $SSH_CONFIG
if ! grep -q "PermitRootLogin no" $SSH_CONFIG; then
    echo "PermitRootLogin no" | sudo tee -a $SSH_CONFIG
fi

# 查看并配置失败5次封禁ip
FAIL2BAN_CONFIG="/etc/fail2ban/jail.local"
sudo cp /etc/fail2ban/jail.conf $FAIL2BAN_CONFIG
sudo sed -i 's/^maxretry =.*/maxretry = 5/' $FAIL2BAN_CONFIG
sudo systemctl restart fail2ban

# 密码要求至少8位，必须包含至少一位大小写字母、数字、字符
PWQUALITY_CONFIG="/etc/security/pwquality.conf"
sudo sed -i 's/^# minlen =.*/minlen = 8/' $PWQUALITY_CONFIG
sudo sed -i 's/^minlen =.*/minlen = 8/' $PWQUALITY_CONFIG
sudo sed -i 's/^# ucredit =.*/ucredit = -1/' $PWQUALITY_CONFIG
sudo sed -i 's/^ucredit =.*/ucredit = -1/' $PWQUALITY_CONFIG
sudo sed -i 's/^# lcredit =.*/lcredit = -1/' $PWQUALITY_CONFIG
sudo sed -i 's/^lcredit =.*/lcredit = -1/' $PWQUALITY_CONFIG
sudo sed -i 's/^# dcredit =.*/dcredit = -1/' $PWQUALITY_CONFIG
sudo sed -i 's/^dcredit =.*/dcredit = -1/' $PWQUALITY_CONFIG
sudo sed -i 's/^# ocredit =.*/ocredit = -1/' $PWQUALITY_CONFIG
sudo sed -i 's/^ocredit =.*/ocredit = -1/' $PWQUALITY_CONFIG

# 密码不能与前三次相同
PAM_PASSWORD_CONFIG="/etc/pam.d/system-auth"
sudo sed -i 's/password\s\+sufficient\s\+pam_unix.so sha512 shadow nullok try_first_pass use_authtok/password    sufficient    pam_unix.so sha512 shadow nullok try_first_pass use_authtok remember=3/' $PAM_PASSWORD_CONFIG

# 查看配置并设置90天密码过期
sudo chage -M 90 root
cut -d: -f1 /etc/passwd | while IFS= read -r user; do
    sudo chage -M 90 "$user"
done


# 查看并禁用telnet
if [ "$PACKAGE_MANAGER" = "apt" ]; then
    sudo apt-get remove telnetd -y
elif [ "$PACKAGE_MANAGER" = "yum" ]; then
    sudo yum remove telnet-server -y
elif [ "$PACKAGE_MANAGER" = "dnf" ]; then
    sudo dnf remove telnet-server -y
fi

# 重启ssh服务使配置生效
sudo systemctl restart sshd

echo "SSH安全配置完成。"