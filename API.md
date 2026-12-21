# 字符串插值接口草案

建议导入名为 `template_interpolate`。以下为讨论用伪签名，未承诺 K ABI。

```text
substitute(src: const u8[:], context: const u8[:], html: bool, depth: i64, limit: i64, steps: i64, out: u8[>..]&, offset: i64&) -> i64
substitute_plain(src: const u8[:], context: const u8[:], limit: i64, out: u8[>..]&) -> i64
validate(src: const u8[:], depth: i64, offset: i64&) -> i64
has_placeholders(src: const u8[:]) -> bool
interpolate_diagnostic(rc: i64) -> const u8[:]
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 模板源与变量表，首个夹具使用「为字符串插值构造最小有效模板源与变量表，调用 substitute。对照组覆盖空变量、嵌套列表和带引号数据」 |
| 成功 | 返回渲染结果及诊断，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。递归超过预算时停止 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |
