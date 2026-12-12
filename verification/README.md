# 有限域契约验证

- 实现提交 `a995c9a9047f4b7a5783b73ebfd8846a952603e7`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为对 JSON 对象做美元花括号插值，支持点路径、双美元转义、each 嵌套列表、if 与 unless、else、当前项与索引、可选 HTML 转义。严格拒绝缺失变量，插入值不二次执行。模板深度 0–128，可限制执行步数与输出字节。仅验证美元语法，未实现任意表达式。
- [独立判据及枚举](model.k) 生成 150 个观察值，期望为真的有 32 个，为假的有 118 个。
- 输入边界为外层列表 0–4 项、转义开关、三档深度、五档预算，独立核对两层循环、空分支、超限与失败保留。另测引号、空值、变量遮蔽、字面占位符、错配结束标签、缺失变量和重放。
- 契约文件 SHA-256 为 `c7ccd3fa8f6dc94bffb60c879768f7be6149697df7bb15bdf5a273a8c7f259d2`。

## 结果

```text
states: 299 generated, 150 distinct, 0 left on queue, depth 2
actions (times enabled): Done=149 Evaluate=149
VERDICT: PASS
states: 301 generated, 151 distinct, 0 left on queue, depth 2
actions (times enabled): Done=150 Evaluate=150
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `context, 0, html, depth` 改为 `context, 0, !html, depth` 后，第 41 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
