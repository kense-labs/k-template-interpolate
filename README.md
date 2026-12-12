# k-template-interpolate

K0363 · 字符串插值 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

对 JSON 对象做美元花括号插值，支持点路径、双美元转义、each 嵌套列表、if 与 unless、else、当前项与索引、可选 HTML 转义。严格拒绝缺失变量，插入值不二次执行。模板深度 0–128，可限制执行步数与输出字节。仅验证美元语法，未实现任意表达式。

## 使用与验证

在消费项目运行 `k add kense-labs/k-template-interpolate` 和 `k lock`，然后在源码中使用 `import template_interpolate;`。

[实现](template_interpolate.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

外层列表 0–4 项、转义开关、三档深度、五档预算，独立核对两层循环、空分支、超限与失败保留。另测引号、空值、变量遮蔽、字面占位符、错配结束标签、缺失变量和重放。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
