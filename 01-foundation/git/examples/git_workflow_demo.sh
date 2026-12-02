#!/usr/bin/env bash
# Day 1 代码实验：Git 最小工作流演示
#
# 目的：在临时目录里完整走一遍 init -> add -> commit -> branch -> merge，
#       不动当前仓库，不留下垃圾。
#
# 运行：bash examples/git_workflow_demo.sh
# 观察：最后的 git log --graph，理解 commit 之间的父子关系。

set -euo pipefail

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

step() {
    printf '\n========== %s ==========\n' "$1"
}

cd "$WORKDIR"

step "1. 初始化仓库"
git init -q -b main
git config user.name "Day1 Demo"
git config user.email "day1@example.com"
echo "工作目录: $WORKDIR"

step "2. 第一次提交"
printf 'hello git\n' > notes.txt
git status --short
git add notes.txt
git commit -q -m "docs: add initial notes"
git log --oneline

step "3. 在 main 上再提交一次"
printf 'second line\n' >> notes.txt
git commit -qam "docs: append second line"
git log --oneline

step "4. 创建并切换到 feature 分支"
git checkout -q -b feature/probe
printf 'feature line\n' >> notes.txt
git commit -qam "feat: add feature line"
echo "当前分支: $(git branch --show-current)"

step "5. 回到 main，制造分叉"
git checkout -q main
printf 'main-only line\n' >> notes.txt
git commit -qam "docs: add main-only line"

step "6. 合并 feature 回 main"
git merge -q --no-edit feature/probe || {
    echo "出现冲突 —— 这正是需要练习的场景"
    echo "冲突内容:"; cat notes.txt
    printf 'hello git\nsecond line\nmain-only line\nfeature line\n' > notes.txt
    git add notes.txt
    git commit -q -m "fix: resolve merge conflict"
}

step "7. 最终 DAG"
git log --oneline --graph --all

step "8. 三个区域的状态"
echo "--- git status ---"
git status --short
echo "--- 暂存区 vs 工作区（此时应无差异）---"
git diff --stat
git diff --cached --stat

step "9. 回答实验问题"
cat <<'EOF'
Q: git log --graph 里节点之间的箭头方向是什么含义?
A: 指向父节点 —— commit 记录"我从哪里来"。

Q: feature 分支的 commit merge 回 main 后 DAG 是什么形状?
A: 一个分叉点 + 汇合点；用 --no-ff 时是菱形，fast-forward 时是直线。

Q: 只 git add 不 commit，git status 显示什么?
A: 暂存区里显示 "A"/"M"（绿色），工作区仍显示改动状态。
EOF

echo ""
echo "实验完成。临时目录 $WORKDIR 已由 trap 自动清理。"
