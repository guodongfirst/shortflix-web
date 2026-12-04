# shortflix-web

桃子无限科技有限公司官网，静态页面。

推送到 `master` 后，GitHub Webhook 直接触发阿里云云效，自动校验页面并生成带 SHA256 清单的发布包，上传服务器后调用现有发布入口；健康检查失败时回滚。开发者无需本地构建或部署。

流水线配置和重试方式见 [云效发布说明](.yunxiao/README.md)。服务器初始化仍使用 `deploy/release.sh` 和 `deploy/shortflix-web.sudoers`。

备案号下来之后，改各页页脚的 `.icp`。
