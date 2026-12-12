# k-kv-snapshot

K0638 · 一致性快照 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

对完整 KB01 日志按指定修订复制独立前缀及按键排序的存活记录索引，修订间隙返回之前最后一次提交，拒绝未来修订。保存时用 KS01 封装长度及 CRC32 后原子替换文件，重开后重新生成索引。保留历史，调用方持有快照字节。未实现磁盘同步保证、并发快照、压缩或远程服务。

## 使用与验证

在消费项目运行 `k add kense-labs/k-kv-snapshot` 和 `k lock`，然后在源码中使用 `import kv_snapshot;`。

[实现](kv_snapshot.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

八种删除序列、九个快照请求点、完整或截断或损坏的日志。检查有效修订、可见键、值、字节范围和失败原状。另测磁盘快照逐字节截断、翻转、空值、独立副本与重开。未证明任意损坏可检测。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
