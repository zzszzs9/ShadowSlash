#!/usr/bin/env bash
# 用法：bash tools/ci_check_logs.sh import.log smoke.log
# 任何一项不满足即退出码 1。进程退出时的「资源仍在使用 / ObjectDB 泄漏」提示为无头脚本直接退出噪声，已过滤。
set -u
IMPORT_LOG="${1:?缺少 import.log}"
SMOKE_LOG="${2:?缺少 smoke.log}"
NOISE='RID allocations|resources still in use|ObjectDB|leaked at exit'
fail=0

if grep -E "SCRIPT ERROR|Parse Error" "$IMPORT_LOG"; then
  echo "::error::导入阶段存在脚本错误"
  fail=1
fi
if ! grep -q "ALL DONE" "$SMOKE_LOG"; then
  echo "::error::冒烟测试没有跑完（缺少 ALL DONE）"
  fail=1
fi
if grep -E "SCRIPT ERROR|^ERROR" "$SMOKE_LOG" | grep -v -i -E "$NOISE"; then
  echo "::error::冒烟测试期间出现脚本错误"
  fail=1
fi
[ "$fail" -eq 0 ] && echo "日志检查通过"
exit "$fail"
