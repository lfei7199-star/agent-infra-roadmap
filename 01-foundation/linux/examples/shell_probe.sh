#!/usr/bin/env bash
# Day 1 代码实验：Shell 四件事 —— 文件、权限、fd、退出码
#
# 运行：bash examples/shell_probe.sh
# 注意：本脚本在 Git Bash 下也能跑；/proc 相关段落会自动跳过。

set -uo pipefail

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

step() {
    printf '\n========== %s ==========\n' "$1"
}

cd "$WORKDIR"

step "1. 一切皆文件 / 路径命名空间"
printf 'alpha\nbeta\ngamma\n' > sample.txt
echo "--- ls -l 输出 ---"
ls -l sample.txt
echo "--- /dev/null 也是文件 ---"
ls -l /dev/null

step "2. 权限位 rwx"
printf '#!/bin/sh\necho hi\n' > tool.sh
chmod 755 tool.sh
chmod 640 sample.txt
echo "--- 755 vs 640 ---"
ls -l tool.sh sample.txt
echo "解读: 755 = user(rwx) group(r-x) other(r-x)"
echo "      640 = user(rw-) group(r--) other(---)"
echo "注意: 目录的 x 位是搜索权，不是执行权。"
echo "环境差异(实测): Git Bash / Windows 上 chmod 640 后 ls -l 仍显示 644。"
echo "  NTFS ACL 与 POSIX rwx 不是一一对应，见 11-retrospective/project/2026-12-03-chmod-git-bash.md"

step "3. 管道与重定向（fd 0/1/2）"
echo "--- 管道: 统计行数 ---"
cat sample.txt | wc -l
echo "--- 管道 + grep ---"
cat sample.txt | grep -c 'a'
echo "--- 重定向: stdout 进文件 ---"
printf 'to stdout\n' > out.txt
echo "out.txt 内容: $(cat out.txt)"
echo "--- 顺序敏感对比 ---"
( printf 'normal out\n'; printf 'error msg\n' >&2 ) > a.log 2>&1
( printf 'normal out\n'; printf 'error msg\n' >&2 ) 2>&1 > b.log
echo "a.log (> file 2>&1): $(tr '\n' '|' < a.log)"
echo "b.log (2>&1 > file): $(tr '\n' '|' < b.log)"
echo "b.log 的 error msg 去哪了? 留在终端（上面的 error msg 就是它）。"

step "4. 退出码与 && / ||"
true && echo "true && -> 执行了"
false && echo "这行不该出现"
false || echo "false || -> 执行了"
echo "上一条命令退出码: $?"
grep -q 'alpha' sample.txt && echo "grep 命中 -> exit 0"

step "5. pipefail 的作用"
set +o pipefail
false | true
echo "不开 pipefail，false | true 的退出码: $? （前置失败被吞）"
set -o pipefail
false | true
echo "开了 pipefail，false | true 的退出码: $? （捕获到前置失败）"
set +o pipefail

step "6. 进程信息"
echo "当前 shell PID: $$"
if [ -r "/proc/$$/status" ]; then
    echo "--- /proc/\$\$/status 前 5 行 ---"
    head -5 "/proc/$$/status"
else
    echo "(/proc 不可用，Git Bash 环境 —— 跳过)"
fi

step "7. 实验问题"
cat <<'EOF'
Q: ls -l 第一个字段每一位什么意思?
A: 第 1 位是类型(- 普通文件 / d 目录)，后 9 位分三组 rwx: user/group/other。

Q: 2>&1 > file 和 > file 2>&1 的错误信息分别去哪?
A: 前者 stderr 留在终端（它复制的是重定向前的 stdout）；
   后者 stderr 和 stdout 都进 file。

Q: 管道不开 pipefail，a | b 的退出码取谁的?
A: 取最后一个命令 b 的。前面的失败会被静默吞掉。
EOF

echo ""
echo "实验完成。临时目录 $WORKDIR 已由 trap 自动清理。"
