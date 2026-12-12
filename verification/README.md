# 有限域契约验证

- 实现提交 `ee86123a1bd9cfcab0a65903f6c69f5656f210ce`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为对完整 KB01 日志按指定修订复制独立前缀及按键排序的存活记录索引，修订间隙返回之前最后一次提交，拒绝未来修订。保存时用 KS01 封装长度及 CRC32 后原子替换文件，重开后重新生成索引。保留历史，调用方持有快照字节。未实现磁盘同步保证、并发快照、压缩或远程服务。
- [独立判据及枚举](model.k) 生成 216 个观察值，期望为真的有 56 个，为假的有 160 个。
- 输入边界为八种删除序列、九个快照请求点、完整或截断或损坏的日志。检查有效修订、可见键、值、字节范围和失败原状。另测磁盘快照逐字节截断、翻转、空值、独立副本与重开。未证明任意损坏可检测。
- 契约文件 SHA-256 为 `295ad0aea181674ab7f7d97bcef953be3c4d0c814720188fac60533cc298d92a`。

## 结果

```text
states: 431 generated, 216 distinct, 0 left on queue, depth 2
actions (times enabled): Done=215 Evaluate=215
VERDICT: PASS
states: 433 generated, 217 distinct, 0 left on queue, depth 2
actions (times enabled): Done=216 Evaluate=216
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `row.revision > at` 改为 `row.revision >= at` 后，第 9 号观察值出现反例。预期 1，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
