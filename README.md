# k-fs-sandbox

K0120 · 限定根目录访问 · **v0.1.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

限定根目录沙箱路径解析器(RESOLVE_BENEATH 语义)，词法栈归约相对路径，拒绝绝对路径、反斜杠、空字节与逃逸根目录的 .. 遍历。

## 架构与安装

根门面 [`fs_sandbox.k`](fs_sandbox.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import fs_sandbox;`：

```sh
k add kense-labs/k-fs-sandbox --version "^0.1.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](fs_sandbox.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：枚举合法嵌套/回退路径、根目录逃逸 ../、绝对路径与反斜杠路径，核对防逃逸守卫与规范化输出前缀。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
