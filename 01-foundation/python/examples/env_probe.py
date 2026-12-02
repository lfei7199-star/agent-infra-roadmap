"""Day 1 代码实验：Python 环境探针。

目的：把"我在哪个环境里"从猜测变成可打印的事实。

运行：
    python examples/env_probe.py

观察：
    1. sys.executable 是否指向 .venv（若已激活）
    2. sys.prefix != sys.base_prefix 说明确实在虚拟环境里
    3. sys.path[0] 是什么 —— 它优先级最高，会遮蔽 site-packages
"""

from __future__ import annotations

import importlib.util
import os
import sys
import sysconfig


def hr(title: str) -> None:
    print(f"\n{'=' * 60}\n{title}\n{'=' * 60}")


def main() -> None:
    hr("1. 解释器身份")
    print(f"sys.executable   : {sys.executable}")
    print(f"sys.version      : {sys.version.split()[0]}")
    print(f"sys.prefix       : {sys.prefix}")
    print(f"sys.base_prefix  : {sys.base_prefix}")
    print(f"VIRTUAL_ENV      : {os.environ.get('VIRTUAL_ENV', '<未设置>')}")

    in_venv = sys.prefix != sys.base_prefix
    print(f"\n=> 是否在虚拟环境: {'YES' if in_venv else 'NO'}")
    if not in_venv:
        print("   提示: python -m venv .venv && source .venv/bin/activate")

    hr("2. sys.path 解析顺序（命中即止）")
    for i, path in enumerate(sys.path):
        marker = "  <-- 第一优先级，会遮蔽后面所有条目" if i == 0 else ""
        print(f"  [{i}] {path}{marker}")

    hr("3. 模块落点（find_spec 给出硬证据）")
    for name in ("sys", "json", "pip", "pydantic", "httpx"):
        try:
            spec = importlib.util.find_spec(name)
        except (ImportError, ValueError) as exc:
            print(f"  {name:<12} -> 解析失败: {exc}")
            continue
        if spec is None:
            print(f"  {name:<12} -> NOT FOUND")
        else:
            origin = spec.origin or "<built-in / namespace>"
            print(f"  {name:<12} -> {origin}")

    hr("4. site-packages 位置")
    print(f"purelib : {sysconfig.get_paths()['purelib']}")
    print(f"platlib : {sysconfig.get_paths()['platlib']}")

    hr("5. 结论检查")
    checks = [
        ("解释器路径可确定", bool(sys.executable)),
        ("虚拟环境状态可判定", isinstance(in_venv, bool)),
        ("模块落点可定位", importlib.util.find_spec("json") is not None),
    ]
    for label, ok in checks:
        print(f"  [{'PASS' if ok else 'FAIL'}] {label}")

    if not in_venv:
        print("\n注意: 当前不在虚拟环境中。请激活后重跑，对比输出变化。")


if __name__ == "__main__":
    main()
