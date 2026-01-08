@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

:: 读取白名单文件
set "whiteListFile=%~dp0white.txt"
set "whiteListCount=0"
if exist "%whiteListFile%" (
    echo 发现白名单文件: %whiteListFile%
    for /f "usebackq delims=" %%W in ("%whiteListFile%") do (
        set /a "whiteListCount+=1"
        set "whiteList[!whiteListCount!]=%%W"
        echo 白名单 [!whiteListCount!]: %%W
    )
    echo.
)

:InputDirectory
set "dirPath="
for /f "usebackq delims=" %%I in (`powershell -Command "Add-Type -AssemblyName Microsoft.VisualBasic; [Microsoft.VisualBasic.Interaction]::InputBox('请输入要扫描空白目录的路径:', '输入目录', '%CD%')"`) do set "dirPath=%%I"

if "%dirPath%"=="" (
    echo "未输入目录，程序退出。"
    pause
    exit /b
)

if not exist "%dirPath%" (
    echo "目录不存在: %dirPath%"
    goto InputDirectory
)

echo 正在扫描目录: %dirPath%
echo 正在查找空白目录...

set "emptyDirCount=0"
set "tempFile=%temp%\empty_dirs_%random%.txt"

:: 扫描所有空白目录并保存到临时文件
echo. > "%tempFile%"
for /f "delims=" %%D in ('dir "%dirPath%" /ad /b /s 2^>nul') do (
    dir "%%D" /b /a 2>nul | findstr . >nul
    if errorlevel 1 (
        :: 检查是否在白名单中
        set "isWhiteListed=0"
        if %whiteListCount% gtr 0 (
            for /l %%I in (1,1,%whiteListCount%) do (
                if "%%D"=="!whiteList[%%I]!" set "isWhiteListed=1"
            )
        )
        if !isWhiteListed! equ 0 (
            set /a "emptyDirCount+=1"
            echo %%D >> "%tempFile%"
        )
    )
)

if %emptyDirCount% equ 0 (
    echo 未找到空白目录。
    del "%tempFile%" 2>nul
    pause
    exit /b
)

:: 显示找到的空白目录
echo.
echo 找到的空白目录列表:
echo ====================
set "index=0"
for /f "usebackq delims=" %%D in ("%tempFile%") do (
    set /a "index+=1"
    if !index! leq %emptyDirCount% (
        echo [!index!] %%D
    )
)
echo ====================
echo 共找到 %emptyDirCount% 个空白目录。
echo.

:ConfirmAction
set "choice="
echo 请选择操作:
echo "1. 删除所有空白目录"
echo "2. 手动选择要删除的目录"
echo "3. 取消操作"
set /p "choice=请输入选择 (1/2/3): "

if "%choice%"=="1" goto DeleteAll
if "%choice%"=="2" goto SelectDelete
if "%choice%"=="3" (
    echo 操作已取消。
    goto Cleanup
)
goto ConfirmAction

:DeleteAll
echo.
echo 正在删除所有空白目录...
set "deletedCount=0"
for /f "usebackq delims=" %%D in ("%tempFile%") do (
    rd "%%D" 2>nul && (
        echo 已删除: %%D
        set /a "deletedCount+=1"
    ) || (
        echo 删除失败: %%D
    )
)
echo.
echo 完成！共删除 %deletedCount% 个空白目录。
goto Cleanup

:SelectDelete
echo.
echo 请输入要删除的目录编号（多个编号用逗号分隔，如：1,3,5 或 1，3，5）:
echo 或输入 ALL 删除所有，输入 CANCEL 取消
set /p "selected="

if /i "%selected%"=="CANCEL" (
    echo 操作已取消。
    goto Cleanup
)

if /i "%selected%"=="ALL" goto DeleteAll

:: 替换中文逗号为英文逗号
set "selected=%selected:，=,%"
:: 去除所有空格
set "selected=%selected: =%"

echo.
echo 开始删除选定的目录...
set "deletedCount=0"

:: 逐个处理选中的编号
for %%N in (%selected%) do (
    set "index=0"
    for /f "usebackq delims=" %%D in ("%tempFile%") do (
        set /a "index+=1"
        if !index! equ %%N (
            echo 正在删除 [!index!]: %%D
            rd "%%D" 2>nul && (
                echo 已删除: %%D
                set /a "deletedCount+=1"
            ) || (
                echo 删除失败: %%D
            )
        )
    )
)

echo.
echo 完成！共删除 %deletedCount% 个空白目录。

:Cleanup
del "%tempFile%" 2>nul
echo.
pause
