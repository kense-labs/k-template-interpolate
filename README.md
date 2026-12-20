# k-template-interpolate

K0363 · 字符串插值 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

对 JSON 对象做美元花括号插值，支持点路径、双美元转义、each 嵌套列表、if 与 unless、else、当前项与索引、可选 HTML 转义。严格拒绝缺失变量，插入值不二次执行。模板深度 0–128，可限制执行步数与输出字节。仅验证美元语法，未实现任意表达式。

## 架构与安装

根门面 [`template_interpolate.k`](template_interpolate.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import template_interpolate;`：

```sh
k add kense-labs/k-template-interpolate --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](template_interpolate.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：外层列表 0–4 项、转义开关、三档深度、五档预算，独立核对两层循环、空分支、超限与失败保留。另测引号、空值、变量遮蔽、字面占位符、错配结束标签、缺失变量和重放。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
