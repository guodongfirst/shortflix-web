# 云效自动发布

- 流水线：[shortflix-web](https://flow.aliyun.com/pipelines/5441705/current)
- 代码源：`guodongfirst/shortflix-web`，仅 `master` 分支，过滤规则 `^master$`。
- 触发方式：GitHub 原生 Webhook。每次主分支 push 后，云效自动执行测试、构建、上传和健康检查。
- 构建入口：`bash .yunxiao/build.sh`；发布入口：`bash .yunxiao/deploy.sh`。
- 发布保留 SHA256 清单、以提交 SHA 标识的发布目录、服务器部署锁及失败回滚。后端保留结构迁移和业务 SQL 的幂等执行检查。

构建使用云效中国香港默认集群（`public/cn-hongkong`），以稳定连接 GitHub 和公共依赖仓库。

## 云效配置

`pipeline.yml` 保存已配置的 YAML 副本。修改流水线结构时，需要同步修改云效“流程配置”及该文件；普通业务代码 push 自动使用对应提交，不需要改流水线。

流水线关联变量组 `Shortflix 生产发布`（ID `yzElMD33JXupfDWN`），其中所有变量均设为私密：

| 变量 | 用途 |
| --- | --- |
| `ECS_HOST`、`ECS_PORT`、`ECS_USER` | ECS SSH 连接 |
| `ECS_KNOWN_HOSTS` | 已验证的 SSH 主机指纹，严格检查 |
| `ECS_SSH_KEY_B64` | `deploy` 专用 SSH 私钥的 Base64 内容 |
| `GITHUB_WEBHOOK_SECRET` | GitHub push 回调签名校验 |

`deploy` 账号仅通过现有 sudoers 执行项目发布入口。流水线启用任务并发数 1，同一项目的发布按序执行。

## GitHub 触发与重试

仓库 Settings → Webhooks 中配置云效流水线源回调，事件仅选择 push，使用 JSON、HTTPS 和签名密钥，保持 SSL 校验开启。回调地址与密钥不提交到代码库。发布失败可以在云效页面重新运行。

旧的 GitHub 部署保留在 `deploy-legacy.yml`，仅支持手工触发，不响应 push。

## 发布结果通知个人飞书

发布任务（包含 ECS 发布和健康检查）成功或失败后，由云效 `FeishuPlugin` 通过个人飞书机器人 webhook 推送通知，取消不推送。标题后保留一个空行，下面连续显示流水线、执行人和运行状态；仅失败消息附本次运行链接。执行人取本次构建提交的 Git 作者（`git log -1 --format=%an`），不使用云效账号名。若代码尚未获取即失败，明确显示提交人未获取。

通知发送到个人飞书「Shortflix 发布通知」群的「云效发布通知」机器人，已启用签名校验。接收地址和签名密钥分别由 `Shortflix 生产发布` 私密变量组中的 `FEISHU_SUCCESS_WEBHOOK`、`FEISHU_SUCCESS_SECRET` 提供，不在仓库中保存实际值。
